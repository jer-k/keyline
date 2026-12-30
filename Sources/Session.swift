import SwiftUI
#if os(iOS)
import UIKit
#endif

enum Screen { case library, setup, practice, results, history, foundation }
enum Shelf: String, CaseIterable { case studies = "Lessons", foundations = "Foundations", songs = "My music" }

@MainActor
final class Session: ObservableObject {
    @Published var screen = Screen.library
    @Published var shelf = Shelf.studies
    @Published var journal = Journal()
    @Published var songs = [Lesson]()
    @Published var issue: String?
    @Published var busy = false
    @Published var source: String?
    @Published var selected = Lesson.studies[0]
    @Published var hand = Hand.right
    @Published var part: Int?
    @Published var metronome = UserDefaults.standard.bool(forKey:"metronome") {
        didSet { if !demo { UserDefaults.standard.set(metronome,forKey:"metronome") } }
    }
    private var clickBeat: Int?
    @Published var mode = Mode.learn
    @Published var bpm = 60
    @Published var first = 1
    @Published var last = 4
    @Published var round = Round()
    @Published var flash: Int?
    @Published var guide: Guide = Guide(rawValue:UserDefaults.standard.string(forKey:"guide") ?? "") ?? .both {
        didSet { if demo { return }; UserDefaults.standard.set(guide.rawValue,forKey:"guide") }
    }
    @Published var finish: Finish = Finish(rawValue:UserDefaults.standard.string(forKey:"finish") ?? "") ?? .ivory {
        didSet { if demo { return }; UserDefaults.standard.set(finish.rawValue,forKey:"finish") }
    }
    @Published var fingers = !UserDefaults.standard.bool(forKey:"hideFingers") {
        didSet { if demo { return }; UserDefaults.standard.set(!fingers,forKey:"hideFingers") }
    }
    private(set) var keys = Keyboard(Lesson.studies[0])
    private(set) var activeHands = Hand.right
    private let input = MIDIInput()
    private let audio = KeysAudio()
    private let library: Library
    private var release: Task<Void,Never>?
    private var isLoaded = false
    private let demo: Bool
    private var historyAvailable = true
    var now: Double { ProcessInfo.processInfo.systemUptime }
    var full: Bool { first==1 && last==selected.bars && hand==selected.hands && part==nil }
    var number: Int? { Lesson.studies.firstIndex(where:{ $0.id == selected.id }).map { $0+1 } }
    var subtitle: String {
        if let number { return String(format:"Étude  №  %02d",number) }
        return selected.imported ? "Répertoire" : "À vue"
    }
    var resume: Lesson? { (Lesson.studies+songs).first(where:{ $0.id==journal.lastID }) }
    #if os(macOS)
    private var monitor: Any?
    #endif
    init(library: Library = .local, demo: Bool = false) {
        self.library = library
        self.demo = demo
    }
    func connect() {
        guard !isLoaded, !demo else { return }
        isLoaded = true
        do { journal = try library.loadJournal() }
        catch { historyAvailable = false; issue = "Couldn’t read your practice history. \(error.localizedDescription)" }
        input.onStatus = { [weak self] name in
            if self?.source != nil && name == nil { self?.pause() }
            self?.source = name
        }
        input.onNote = { [weak self] key in self?.press(key,local:false) }
        input.start()
        #if os(macOS)
        monitor = NSEvent.addLocalMonitorForEvents(matching:.keyDown) { [weak self] event in
            guard let self, self.screen == .practice, NSApp.keyWindow != nil,
                  event.modifierFlags.intersection([.command,.control,.option]).isEmpty,
                  let letter = event.charactersIgnoringModifiers?.lowercased().first else { return event }
            if letter == " " {
                if !event.isARepeat { self.toggle() }
                return nil
            }
            guard let i = Lesson.shortcuts.firstIndex(of:letter), self.keys.whites.indices.contains(i) else { return event }
            if !event.isARepeat { self.press(self.keys.whites[i]) }
            return nil
        }
        #endif
        busy = true
        Task {
            let storage = library
            do {
                let catalog = try await Task.detached { try storage.catalog() }.value
                songs = catalog.items
                if catalog.skipped>0 { issue = "Skipped \(catalog.skipped) unreadable local scores. You can reimport them from Files." }
            }
            catch { issue = error.localizedDescription }
            busy = false
        }
    }
    func add(_ urls: [URL]) {
        busy = true
        let storage = library, old = songs
        shelf = .songs
        Task {
            let (items,errors) = await Task.detached { storage.add(urls,existing:old) }.value
            songs = (songs+items).sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
            busy = false
            if !errors.isEmpty {
                issue = "\(items.count) added, \(errors.count) skipped.\n"+errors.prefix(4).joined(separator:"\n")
            } else if let item = items.first, items.count==1 { choose(item) }
        }
    }
    func delete(_ lesson: Lesson) {
        do {
            try library.remove(lesson)
            songs.removeAll { $0.id == lesson.id }
            journal.records.removeValue(forKey:lesson.id)
            if journal.lastID==lesson.id { journal.lastID = "" }
            save()
        } catch { issue = error.localizedDescription }
    }
    private func save() {
        guard !demo, historyAvailable else { return }
        do { try library.write(journal) } catch { issue = error.localizedDescription }
    }
    private(set) var previousScreen = Screen.library
    private(set) var exampleLesson = Lesson.studies[0]
    var topic: FoundationLesson? { FoundationLesson.topic(for:exampleLesson.id) }
    func explain(_ lesson: Lesson) {
        guard screen != .foundation, FoundationLesson.topic(for:lesson.id) != nil else { return }
        pause()
        previousScreen = screen
        exampleLesson = lesson
        screen = .foundation
    }
    func closeExplanation() {
        audio.silence()
        screen = previousScreen
    }
    func previewEvent(_ event: Strike, bpm: Int) {
        if screen == .foundation && !demo { audio.demonstrate(event,bpm:bpm) }
    }
    func stopPreview() { audio.silence() }
    func previewKey(_ key: Int) {
        if screen == .foundation && !demo { audio.play(key) }
    }
    func choose(_ item: Lesson) {
        selected = item
        bpm = item.bpm
        hand = item.hands
        part = nil
        first = 1; last = item.bars
        mode = .learn
        screen = .setup
    }
    func begin() {
        guard let practice = selected.selected(hand,bars:(first-1)...(last-1),part:part) else {
            issue = "There are no notes for this hand in those measures."
            return
        }
        journal.lastID = selected.id
        save()
        keys = Keyboard(practice)
        activeHands = practice.hands
        round = Round(lesson:practice,mode:mode,bpm:bpm)
        flash = nil
        screen = .practice
        clickBeat = nil
        round.start(now)
    }
    func restart() {
        round = Round(lesson:round.lesson,mode:mode,bpm:bpm)
        flash = nil
        screen = .practice
        clickBeat = nil
        round.start(now)
    }
    func retryBar() {
        let bar = first+(round.weakestBar ?? 0)
        first = bar; last = bar
        mode = .learn
        begin()
    }
    func pause() {
        if screen == .practice && round.phase == .active {
            round.pause(now)
            audio.silence()
        }
    }
    func toggle() {
        if round.phase == .active { pause() } else { round.start(now) }
    }
    func speed(_ value: Int) {
        bpm = max(30,min(200,value))
        round.tempo(bpm,now:now)
    }
    func update() {
        guard screen == .practice, round.phase == .active, mode != .learn else { return }
        let position = round.beat(now)
        let beat = Int(floor(position))
        if metronome && beat != clickBeat {
            clickBeat = beat
            audio.click(accent:beat.isMultiple(of:round.lesson.meter))
        }
        guard let event = round.target, position>=event.beat else { return }
        let i = round.index
        var copy = round
        copy.tick(now)
        guard copy.index != i else { return }
        if mode == .listen {
            for n in i..<min(copy.index,i+4) {
                audio.demonstrate(round.lesson.strikes[n],bpm:bpm)
            }
        }
        round = copy
        checkEnd()
    }
    func press(_ key: Int, local: Bool = true) {
        guard screen == .practice, round.phase == .active, mode != .listen else { return }
        round.press(key,at:now)
        flash = key
        release?.cancel()
        release = Task {
            try? await Task.sleep(for:.milliseconds(155))
            if !Task.isCancelled { flash = nil }
        }
        if local { audio.play(key) }
        checkEnd()
    }
    private func checkEnd() {
        guard round.phase == .finished else { return }
        if mode != .listen {
            journal.save(round,full:full)
            save()
        }
        screen = .results
    }
}
