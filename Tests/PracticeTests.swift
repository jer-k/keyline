import Foundation
import CoreMIDI

@main
struct PracticeTests {
    @MainActor static func main() throws {
        foundations()
        for lesson in Lesson.studies+[Lesson.reading()] {
            precondition(lesson.fitsCasio && lesson.bars == 4)
            var round = Round(lesson:lesson)
            round.start(0)
            precondition(round.beat(30)==0)
            round.press(61,at:30)
            precondition(round.index==0 && round.errors==1)
            for (index,event) in lesson.strikes.enumerated() {
                for key in event.keys.sorted() { round.press(key,at:Double(index+31)) }
            }
            precondition(round.phase == .finished && round.results.first == .good && round.weakestBar==0)
            precondition(round.score < 100 && round.score>90 && round.longest==lesson.strikes.count)
            for tempo in [48,72,120,200] {
                var timed = Round(lesson:lesson,mode:.timed,bpm:tempo)
                timed.start(0)
                precondition(timed.beat(0) == -4)
                timed.press(60,at:0.01)
                precondition(timed.index==0)
                for event in lesson.strikes {
                    for key in event.keys {
                        timed.press(key,at:(event.beat+4)*timed.seconds)
                    }
                }
                precondition(timed.score==100 && timed.phase == .finished)
                timed.tick(300)
                precondition(timed.index==lesson.strikes.count)
            }
        }
        print("PASS   All exercises, new sight reading, retry and perfect runs at 4 tempos")
        var play = Round(mode:.timed,bpm:60)
        play.start(20)
        play.pause(22)
        precondition(play.beat(44) == -2)
        play.start(44)
        play.press(60,at:46.14)
        play.tick(47.25)
        precondition(play.results == [.good,.missed])
        play.press(64,at:48)
        precondition(play.results.last == .perfect && play.streak==1)
        play.tempo(120,now:48)
        precondition(play.beat(48)==2 && play.beat(49)==4)
        play.tick(500)
        precondition(play.phase == .finished && play.index==16 && play.streak==0)
        var listen = Round(mode:.listen,bpm:60)
        listen.start(0); listen.tick(3.9)
        precondition(listen.index==0)
        listen.tick(4); precondition(listen.index==1)
        listen.tick(30); precondition(listen.phase == .finished)
        let duet = Lesson.studies[10]
        var chord = Round(lesson:duet)
        chord.press(48,at:0); chord.press(48,at:0.1)
        precondition(chord.index==0 && chord.remaining == [60])
        chord.press(60,at:1); precondition(chord.index==1)
        precondition(duet.selected(.left,bars:1...2)?.pitches == [48,48])
        precondition(duet.selected(.right,bars:3...3)?.strikes.first?.beat == 0)
        print("PASS   Chords, count-in, pause, live tempo, listening, misses, hand and bar selection")
        try imports()
        try persistence(play,listen)

        let s = Session(demo:true)
        s.choose(Lesson.studies[1]); s.begin()
        for (i,n) in s.selected.pitches.enumerated() {
            if i==10 { s.press(65,local:false) }
            s.press(n,local:false)
        }
        precondition(s.screen == .results && s.round.weakestBar==2 && s.journal.runs==1)
        s.retryBar()
        precondition(s.first==3 && s.last==3 && s.round.lesson.strikes.count==4)
        for n in s.round.lesson.pitches { s.press(n,local:false) }
        precondition(s.screen == .results && s.journal.runs==2 && s.journal.records["five"]?.rounds==1)
        s.restart()
        s.pause(); s.press(60,local:false)
        precondition(s.round.index==0 && s.round.phase == .paused)
        print("PASS   Library → lesson → results → weak bar → replay, preserving full-piece records")
        if CommandLine.arguments.contains("--midi") { midiLoopback() }
    }
    @MainActor static func foundations() {
        let topics = FoundationLesson.chapters.flatMap(\.topics)
        precondition(topics.map(\.id) == Lesson.studies.map(\.id))
        for study in Lesson.studies+[Lesson.reading()] {
            guard let topic = FoundationLesson.topic(for:study.id) else { fatalError("Missing foundation") }
            let example = topic.excerpt(from:study)
            precondition(example.bars == topic.bars && !topic.idea.isEmpty && !topic.example.isEmpty)
            precondition(topic.choices.indices.contains(topic.answer) && !topic.reasoning.isEmpty)
            for i in example.strikes.indices {
                precondition(Round(example:example,step:i).target == study.strikes[i])
            }
        }
        let s = Session(demo:true)
        let lesson = Lesson.studies[3]
        s.shelf = .foundations
        s.explain(lesson)
        precondition(s.screen == .foundation && s.topic?.id == "length")
        s.closeExplanation()
        precondition(s.screen == .library && s.shelf == .foundations)
        s.choose(lesson)
        s.bpm = 56
        s.first = 2
        s.explain(lesson)
        s.closeExplanation()
        precondition(s.screen == .setup && s.first==2 && s.bpm==56)
        s.begin()
        s.press(65,local:false)
        let index = s.round.index
        precondition(index == 1)
        s.explain(lesson)
        s.press(64,local:false)
        precondition(s.round.phase == .paused && s.round.index==index)
        s.closeExplanation()
        s.toggle()
        precondition(s.screen == .practice && s.round.index==index && s.round.phase == .active)
        for note in s.round.lesson.strikes.dropFirst() { s.press(note.notes[0].pitch,local:false) }
        precondition(s.screen == .results && s.journal.runs==1)
        s.explain(lesson)
        s.closeExplanation()
        precondition(s.screen == .results && s.journal.runs==1)
        print("PASS   Foundations coverage, examples, answer keys, unscored review, settings and mid-bar resume")
    }

    static func imports() throws {
        let folder = URL(fileURLWithPath:".build/fixtures",isDirectory:true)
        func url(_ file: String) -> URL { folder.appendingPathComponent(file) }
        let xml = try ScoreImport.load(url("score.musicxml"))
        precondition(xml.bpm==83 && xml.title=="Import test" && xml.strikes.map(\.beat)==[0,2,5])
        precondition(xml.strikes[0].keys==[48,60,63] && xml.strikes[0].notes[0].finger==1)
        precondition(xml.strikes[0].notes[1].flat && xml.strikes[1].notes[0].length==3)
        precondition(xml.selected(.left)?.pitches == [48])
        for archive in ["store.mxl","deflate.mxl"] {
            let song = try ScoreImport.load(url(archive))
            precondition(song.strikes==xml.strikes)
        }
        let midi = try ScoreImport.load(url("fixture.mid"))
        precondition(midi.bpm==120 && midi.meter==3 && midi.strikes.count==2)
        precondition(midi.strikes[0].keys==[60,64] && midi.strikes[1].beat==1 && midi.strikes[1].notes[0].length==0.5)
        let parts = try ScoreImport.load(url("parts.mid"))
        precondition(parts.parts?[3]=="Bass" && parts.parts?.count==2)
        precondition(parts.selected(.both,part:3)?.pitches==[48])
        precondition(parts.selected(.right,part:3)==nil)
        let solo = try ScoreImport.load(url("solo.mid"))
        precondition(solo.pitches==midi.pitches && solo.strikes.map(\.beat)==midi.strikes.map(\.beat))
        precondition((try? ScoreImport.load(url("corrupt.mxl")))==nil)
        for name in ["fixture.mid","deflate.mxl"] {
            let data = try Data(contentsOf:url(name))
            for i in 0..<data.count where i<data.count-22 {
                let bad = try? ScoreImport.parse(data.prefix(i),name:name)
                precondition(bad==nil)
            }
        }
        print("PASS   MIDI 0/1, running status, percussion filtering, XML chords, ties, rests, staves, stored and deflated MXL, rejected bad input")
    }
    static func persistence(_ timed: Round,_ listen: Round) throws {
        let store = Library(folder:FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
        defer { try? FileManager.default.removeItem(at:store.folder) }
        var journal = Journal()
        journal.save(timed,full:true)
        journal.save(listen,full:true)
        try store.write(journal)
        let loaded = try store.loadJournal()
        precondition(loaded.runs==1 && loaded.days.count==1 && loaded.records[timed.lesson.id]?.bestPlay==timed.score)
        let (songs,errors) = store.add(["deflate.mxl","score.musicxml","fixture.mid","corrupt.mxl"].map {
            URL(fileURLWithPath:".build/fixtures/"+$0)
        },existing:[])
        let saved = try store.songs()
        precondition(songs.count==2 && errors.count==2 && saved.count==2 && saved.contains(songs[0]))
        try store.remove(songs[0])
        let remaining = try store.songs()
        precondition(remaining==[songs[1]])
        try Data([1,2,3]).write(to:store.folder.appendingPathComponent("broken.keyline"))
        let recovered = try store.catalog()
        precondition(recovered.skipped==1 && recovered.items==remaining)
        print("PASS   Offline persistence, history, bulk import, duplicate handling and removal")
    }
    static func midiLoopback() {
        var client = MIDIClientRef()
        var source = MIDIEndpointRef()
        precondition(MIDIClientCreateWithBlock("Keyline Tests" as CFString, &client, nil) == noErr)
        defer { MIDIClientDispose(client) }
        precondition(MIDISourceCreateWithProtocol(client, "Keyline Test Input" as CFString, ._1_0, &source) == noErr)
        defer { MIDIEndpointDispose(source) }
        var received = [Int]()
        let listener = MIDIInput()
        listener.onNote = { received.append($0) }
        listener.start()
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.2))
        let messages: [UInt32] = [0x20903C64, 0x20803C7F, 0x20903E00, 0x20B0407F, 0x20924055]
        var list = MIDIEventList()
        let packet = MIDIEventListInit(&list, ._1_0)
        _ = MIDIEventListAdd(&list, MemoryLayout<MIDIEventList>.size, packet, 0, messages.count, messages)
        precondition(list.numPackets == 1)
        precondition(MIDIReceivedEventList(source, &list) == noErr)
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.3))
        withExtendedLifetime(listener) {
            precondition(received == [60, 64], "Unexpected MIDI notes: \(received)")
        }
        print("PASS   Virtual Core MIDI source to app input, ignores note-off, zero velocity and pedal")
    }
}
