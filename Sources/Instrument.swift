import Foundation
import CoreMIDI
import AVFoundation

// The Casio supplies its own sound. Only synthesize notes for screen and typing input.
final class KeysAudio {
    private let engine = AVAudioEngine()
    private var voices: [AVAudioPlayerNode] = []
    private var buffers: [Int: AVAudioPCMBuffer] = [:]
    private var next = 0
    private let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!

    func play(_ pitch: Int) { sound(pitch) }
    func click(accent: Bool) { sound(accent ? -1 : -2) }

    private func sound(_ pitch: Int) {
        if voices.isEmpty {
            for _ in 0..<6 {
                let node = AVAudioPlayerNode()
                engine.attach(node)
                engine.connect(node, to: engine.mainMixerNode, format: format)
                voices.append(node)
            }
        }
        if !engine.isRunning {
            do { try engine.start() } catch { print("Audio unavailable: \(error)"); return }
        }
        if buffers[pitch] == nil {
            let frames: AVAudioFrameCount = pitch < 0 ? 1764 : 33075
            guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames),
                  let samples = buffer.floatChannelData?[0] else { return }
            buffer.frameLength = frames
            let hz = pitch < 0 ? (pitch == -1 ? 1570.0 : 1020.0) : 440 * pow(2.0, Double(pitch - 69) / 12)
            for i in 0..<Int(frames) {
                let t = Double(i) / format.sampleRate
                let angle = 2 * Double.pi * hz * t
                let envelope = min(1, t * 240) * exp(-5 * t) * min(1, (0.75 - t) * 30)
                let tone = sin(angle) + 0.28 * sin(2 * angle) + 0.10 * sin(3 * angle)
                samples[i] = pitch < 0 ? Float(0.24*exp(-125*t)*sin(angle)) : Float(0.21 * envelope * tone)
            }
            buffers[pitch] = buffer
        }
        let voice = voices[next]
        next = (next + 1) % voices.count
        voice.stop()
        if let buffer = buffers[pitch] { voice.scheduleBuffer(buffer); voice.play() }
    }
}

final class MIDIInput {
    private var client = MIDIClientRef()
    private var port = MIDIPortRef()
    private var connected = Set<MIDIEndpointRef>()
    var onNote: ((Int) -> Void)?
    var onStatus: ((String?) -> Void)?

    static func noteOn(_ message: MIDIUniversalMessage) -> Int? {
        guard message.type == .channelVoice1, message.channelVoice1.status == .noteOn,
              message.channelVoice1.note.velocity > 0 else { return nil }
        return Int(message.channelVoice1.note.number)
    }

    func start() {
        guard client == 0 else { return }
        let result = MIDIClientCreateWithBlock("Keyline" as CFString, &client) { [weak self] event in
            if event.pointee.messageID == .msgSetupChanged {
                DispatchQueue.main.async { self?.refresh() }
            }
        }
        guard result == noErr else { onStatus?("MIDI unavailable"); return }
        let status = MIDIInputPortCreateWithProtocol(client, "Keys" as CFString, ._1_0, &port) {
            [weak self] list, _ in
            guard let self else { return }
            MIDIEventListForEachEvent(list, { context, _, message in
                guard let context, let key = MIDIInput.noteOn(message) else { return }
                let input = Unmanaged<MIDIInput>.fromOpaque(context).takeUnretainedValue()
                DispatchQueue.main.async { input.onNote?(key) }
            }, Unmanaged.passUnretained(self).toOpaque())
        }
        guard status == noErr else { onStatus?("MIDI unavailable"); return }
        refresh()
    }

    private func refresh() {
        guard port != 0 else { return }
        let available = Set((0..<MIDIGetNumberOfSources()).map { MIDIGetSource($0) })
        for source in connected.subtracting(available) {
            MIDIPortDisconnectSource(port, source)
            connected.remove(source)
        }
        for source in available.subtracting(connected) {
            if MIDIPortConnectSource(port, source, nil) == noErr { connected.insert(source) }
        }
        guard let source = connected.first else { onStatus?(nil); return }
        var name: Unmanaged<CFString>?
        MIDIObjectGetStringProperty(source, kMIDIPropertyDisplayName, &name)
        onStatus?(name?.takeRetainedValue() as String? ?? "MIDI connected")
    }

    deinit { if client != 0 { MIDIClientDispose(client) } }
}
