import Foundation
import zlib

struct ImportIssue: LocalizedError {
    let errorDescription: String?
    init(_ message: String) { errorDescription = message }
}

enum ScoreImport {
    static let limit = 16 * 1024 * 1024
    static let malformed = ImportIssue("The score is damaged or incomplete.")
    static let tooLarge = ImportIssue("Choose a shorter piece (16 MB and 50,000 notes maximum).")
    static func load(_ url: URL) throws -> Lesson {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        guard (try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0) <= limit else { throw tooLarge }
        return try parse(Data(contentsOf: url), name: url.deletingPathExtension().lastPathComponent)
    }
    static func parse(_ data: Data, name: String) throws -> Lesson {
        guard data.count <= limit else { throw tooLarge }
        if data.starts(with: "MThd".utf8) { return try midi(data, name: name) }
        let xml = data.starts(with: [80,75]) ? try MXL.score(data) : data
        let reader = ScoreXML()
        try reader.read(xml)
        return try make(reader.events, name: reader.title.isEmpty ? name : reader.title,
                        meter: reader.meter, bpm: reader.bpm, parts:reader.parts, denominator:reader.denominator)
    }
    static func make(_ events: [(Double,Note)], name: String, meter: Int, bpm: Int, parts: [Int:String], denominator: Int) throws -> Lesson {
        guard !events.isEmpty else { throw ImportIssue("No playable notes found. Choose MIDI, MusicXML or MXL.") }
        guard events.count <= 50000 else { throw tooLarge }
        var strikes: [Strike] = []
        let sorted = events.sorted { $0.0 < $1.0 }
        let offset = floor(sorted[0].0 / Double(meter)) * Double(meter)
        for (time,note) in sorted {
            guard time >= 0, time < 100000, (0...127).contains(note.pitch), note.length > 0 else { throw malformed }
            let beat = time-offset
            if let previous = strikes.last, beat - previous.beat < 0.015 {
                if !previous.notes.contains(where:{ $0.pitch==note.pitch && $0.part==note.part }) { strikes[strikes.count-1].notes.append(note) }
            } else { strikes.append(Strike(beat: beat, notes: [note])) }
        }
        let used = Set(events.compactMap { $0.1.part })
        let tracks = Dictionary(uniqueKeysWithValues:used.map { ($0,parts[$0] ?? "Part "+String($0)) })
        let tip = "Start in Learn to find each note. Listen to the rhythm, then switch to Play. Use the bar controls to focus on a passage."
        return Lesson(id: UUID().uuidString, title: String(name.prefix(120)), tip: tip, strikes: strikes,
                      meter: meter, bpm: min(200,max(30,bpm)), imported: true, parts:tracks, denominator:denominator)
    }

    // Standard MIDI files. Keep quarter-note time independent of the practice tempo.
    static func midi(_ data: Data, name: String) throws -> Lesson {
        var bytes = Cursor(data: data)
        _ = try bytes.take(4)
        let header = try bytes.integer(4)
        guard header >= 6 else { throw malformed }
        let format = try bytes.integer(2), tracks = try bytes.integer(2), ppq = try bytes.integer(2)
        guard format <= 1, (1...256).contains(tracks), (1...32767).contains(ppq) else {
            throw ImportIssue("Use a type 0 or 1 MIDI file with beat-based timing.")
        }
        _ = try bytes.take(header-6)
        var tempo: Int?, meter: Int?, denominator = 4
        var names = [Int:String]()
        var events: [(Double,Note)] = []
        for number in 1...tracks {
            guard try bytes.take(4) == Data("MTrk".utf8) else { throw malformed }
            let length = try bytes.integer(4)
            var track = Cursor(data: try bytes.take(length))
            var tick = 0, status = 0
            var open = [Int:Int]()
            while track.index < length {
                tick += try track.variable()
                let beat = Double(tick)/Double(ppq)
                if try track.peek() >= 128 { status = try track.integer(1) }
                switch status {
                case 0xff:
                    let type = try track.integer(1), size = try track.variable()
                    if type == 3 && size <= 1024 {
                        let text = String(decoding:try track.take(size),as:UTF8.self).trimmingCharacters(in:.whitespacesAndNewlines)
                        if !text.isEmpty { names[number] = String(text.prefix(80)) }
                    } else if type == 0x51, size == 3, tempo == nil {
                        let us = try track.integer(3)
                        if us > 0 { tempo = 60_000_000/us }
                    } else if type == 0x58, size >= 2 {
                        let top = try track.integer(1), power = try track.integer(1)
                        guard power <= 6 else { throw malformed }
                        let beats = try meterLength(top,1 << power)
                        if let meter, meter != beats { throw ImportIssue("Changing meters aren’t supported yet.") }
                        meter = beats
                        denominator = 1 << power
                        _ = try track.take(size-2)
                    } else { _ = try track.take(size) }
                    status = 0
                case 0xf0, 0xf7:
                    let size = try track.variable()
                    _ = try track.take(size)
                    status = 0
                case 0x80...0xef:
                    let key = try track.integer(1)
                    let kind = status >> 4, channel = status & 15
                    let velocity = (kind == 12 || kind == 13) ? 0 : try track.integer(1)
                    guard key < 128, velocity < 128 else { throw malformed }
                    if channel == 9 || (kind != 8 && kind != 9) { continue }
                    let token = channel*128+key
                    if let i = open.removeValue(forKey: token) {
                        events[i].1.length = max(0.125,beat-events[i].0)
                    }
                    if kind == 9 && velocity > 0 {
                        guard events.count < 50000 else { throw tooLarge }
                        open[token] = events.count
                        events.append((beat,Note(pitch:key,left:key<60,part:number)))
                    }
                default: throw malformed
                }
            }
        }
        return try make(events,name:name,meter:meter ?? 4,bpm:tempo ?? 72,parts:names,denominator:denominator)
    }
    static func meterLength(_ top: Int, _ bottom: Int) throws -> Int {
        guard (1...32).contains(top), [1,2,4,8,16].contains(bottom), (top*4)%bottom == 0,
              top*4/bottom <= 16 else { throw ImportIssue("Choose a simple meter such as 3/4, 4/4 or 6/8.") }
        return top*4/bottom
    }
}

private struct Cursor {
    let data: Data
    var index = 0
    func peek() throws -> Int {
        guard index<data.count else { throw ScoreImport.malformed }
        return Int(data[index])
    }
    mutating func take(_ count: Int) throws -> Data {
        guard count >= 0, count <= data.count-index else { throw ScoreImport.malformed }
        defer { index += count }
        return data.subdata(in:index..<index+count)
    }
    mutating func integer(_ size: Int) throws -> Int {
        var value = 0
        for _ in 0..<size { value = try value*256+peek(); index += 1 }
        return value
    }
    mutating func variable() throws -> Int {
        var value = 0
        for _ in 0..<4 {
            let byte = try integer(1)
            value = value*128+(byte&127)
            if byte<128 { return value }
        }
        throw ScoreImport.malformed
    }
}

private final class ScoreXML: NSObject, XMLParserDelegate {
    var events: [(Double,Note)] = []
    var title = "", meter = 4, bpm = 72
    var rootPath: String?
    var parts = [Int:String](), denominator = 4
    private var partNames = [String:String](), partID = ""
    private var text = "", root = "", inNote = false, inMeasure = false, move = 0
    private var time = 0.0, start = 0.0, end = 0.0, previous = 0.0, divisions = 1.0
    private var step: Int?, octave: Int?, finger: Int?, staff: Int?, part = 0, alteration = 0
    private var chord = false, ignore = false, tied = false, hasMeter = false, hasTempo = false
    private var top = 4, length = 0.0, failure: Error?
    private var held: [Int:Int] = [:]

    func read(_ data: Data, container: Bool = false) throws {
        let parser = XMLParser(data:data)
        parser.shouldResolveExternalEntities = false
        parser.shouldProcessNamespaces = true
        parser.delegate = self
        let ok = parser.parse()
        if let failure { throw failure }
        guard ok, root == (container ? "container" : "score-partwise") else {
            throw ImportIssue("Choose a partwise MusicXML, MXL or MIDI file.")
        }
    }
    func parser(_ p: XMLParser, foundCharacters string: String) {
        if text.count < 1024 { text += string.prefix(1024) }
    }
    func parser(_ p: XMLParser, didStartElement name: String, namespaceURI: String?, qualifiedName: String?,
                attributes a: [String:String] = [:]) {
        text = ""
        if root.isEmpty { root = name }
        switch name {
        case "rootfile": if rootPath == nil { rootPath = a["full-path"] }
        case "score-part": partID = a["id"] ?? ""
        case "part":
            parts[part+1] = partNames[a["id"] ?? ""]
            part += 1; time = 0; divisions = 1; held.removeAll()
        case "measure": inMeasure = true; start = time; end = time
        case "sound":
            if !hasTempo, let value = Double(a["tempo"] ?? ""), (1...1000).contains(value) {
                bpm = Int(value.rounded()); hasTempo = true
            }
        case "note":
            inNote = true; chord = false; ignore = false; tied = false; step = nil; octave = nil
            length = 0; finger = nil; staff = nil; alteration = 0
        case "rest","grace","unpitched","cue": ignore = true
        case "chord": chord = true
        case "tie","tied": if a["type"] == "stop" { tied = true }
        case "backup": move = -1
        case "forward": move = 1
        default: break
        }
    }
    func parser(_ p: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?) {
        let value = text.trimmingCharacters(in:.whitespacesAndNewlines)
        let n = Int(value) ?? -999
        func stop(_ error: Error = ScoreImport.malformed) { failure = error; p.abortParsing() }
        switch name {
        case "part-name": if !value.isEmpty { partNames[partID] = String(value.prefix(80)) }
        case "work-title","movement-title": if title.isEmpty { title = value }
        case "divisions":
            guard (1...1000000).contains(n) else { return stop() }
            divisions = Double(n)
        case "beats": top = n
        case "beat-type":
            do {
                let beats = try ScoreImport.meterLength(top,n)
                if hasMeter && beats != meter { return stop(ImportIssue("Changing meters aren’t supported yet.")) }
                meter = beats; denominator = n; hasMeter = true
            } catch { stop(error) }
        case "step": step = ["C":0,"D":2,"E":4,"F":5,"G":7,"A":9,"B":11][value]
        case "alter":
            guard (-2...2).contains(n) else { return stop(ImportIssue("Microtonal scores aren’t supported.")) }
            alteration = n
        case "octave": octave = n
        case "staff": staff = n
        case "fingering": if (1...5).contains(n) { finger = n }
        case "duration":
            guard (0...10000000).contains(n) else { return stop() }
            if inNote { length = Double(n)/divisions }
            else if move != 0 { time = max(start,time+Double(move*n)/divisions); end = max(time,end) }
        case "backup","forward": move = 0
        case "measure":
            time = end == start ? start+Double(meter) : end
            inMeasure = false
        case "note":
            inNote = false
            guard inMeasure, part>0 else { return stop() }
            if !chord { previous = time; time += length; end = max(time,end) }
            if ignore { return }
            guard let octave, (-1...9).contains(octave), let step, length > 0 else { return stop() }
            let pitch = (octave+1)*12+step+alteration
            let left = staff.map { $0 > 1 } ?? (part > 1 || pitch < 60)
            if tied, let i = held[pitch], abs(events[i].0+events[i].1.length-previous)<0.001 {
                events[i].1.length += length
            } else {
                guard events.count < 50000 else { return stop(ScoreImport.tooLarge) }
                held[pitch] = events.count
                let note = Note(pitch:pitch,length:length,left:left,finger:finger,flat:alteration<0 && Note.black(max(0,pitch)),part:part)
                events.append((previous,note))
            }
        default: break
        }
    }
}

// Read only the named score and container in memory. Never extract archive paths to disk.
private enum MXL {
    static func score(_ data: Data) throws -> Data {
        let bad = ImportIssue("Couldn’t read the MXL container. Try exporting uncompressed MusicXML.")
        func int(_ pos: Int, _ size: Int = 2) throws -> Int {
            guard pos >= 0, pos+size <= data.count else { throw bad }
            return data[pos..<pos+size].reversed().reduce(0) { $0*256+Int($1) }
        }
        guard data.count >= 22, let footer = data.range(of:Data([80,75,5,6]),options:.backwards,
              in:max(0,data.count-65557)..<data.count)?.lowerBound else { throw bad }
        let count = try int(footer+10)
        guard count<=2048 else { throw bad }
        var position = try int(footer+16,4)
        var entries = [String:Int]()
        for _ in 0..<count {
            guard try int(position,4)==0x02014b50 else { throw bad }
            let length = try int(position+28)
            guard length <= 4096, position+46+length <= data.count else { throw bad }
            let path = String(decoding:data[(position+46)..<(position+46+length)],as:UTF8.self)
            entries[path] = position
            position += try 46+length+int(position+30)+int(position+32)
        }
        func contents(_ name: String) throws -> Data {
            guard let entry = entries[name] else { throw bad }
            let method = try int(entry+10), packed = try int(entry+20,4), size = try int(entry+24,4)
            let local = try int(entry+42,4)
            guard try int(local,4)==0x04034b50, try int(entry+8)&1 == 0, size>0, size<=ScoreImport.limit else { throw bad }
            let first = try local+30+int(local+26)+int(local+28)
            guard packed>0, first+packed<=data.count else { throw bad }
            var input = [UInt8](data[first..<first+packed])
            var output = [UInt8](repeating:0,count:size)
            if method==0 && size==packed { output = input }
            else if method==8 {
                var stream = z_stream()
                guard inflateInit2_(&stream,-MAX_WBITS,ZLIB_VERSION,Int32(MemoryLayout<z_stream>.size))==Z_OK else { throw bad }
                defer { inflateEnd(&stream) }
                let status = input.withUnsafeMutableBufferPointer { src in
                    output.withUnsafeMutableBufferPointer { dst in
                        stream.next_in = src.baseAddress; stream.avail_in = uInt(packed)
                        stream.next_out = dst.baseAddress; stream.avail_out = uInt(size)
                        return inflate(&stream,Z_FINISH)
                    }
                }
                guard status==Z_STREAM_END, stream.total_out==size else { throw bad }
            } else { throw bad }
            guard try int(entry+16,4)==Int(crc32(0,output,uInt(size))) else { throw bad }
            return Data(output)
        }
        let reader = ScoreXML()
        try reader.read(contents("META-INF/container.xml"),container:true)
        guard let path = reader.rootPath else { throw bad }
        return try contents(path)
    }
}
