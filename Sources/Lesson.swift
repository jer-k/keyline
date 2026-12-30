import Foundation

enum Hand: String, Codable, CaseIterable { case right = "Right", left = "Left", both = "Both" }
enum Mode: String, CaseIterable, Codable { case learn = "Learn", timed = "Play", listen = "Listen" }
enum Finish: String, CaseIterable { case ivory = "Ivory", walnut = "Walnut" }
enum Guide: String, CaseIterable { case both = "Both", faded = "Faded", staff = "Staff only" }

struct Note: Equatable, Codable {
    var pitch: Int
    var length: Double = 1
    var left = false
    var finger: Int?
    var flat = false
    var part: Int?

    static let names = ["C","C♯","D","D♯","E","F","F♯","G","G♯","A","A♯","B"]
    static func name(_ key: Int) -> String { names[key % 12] + String(key / 12 - 1) }
    static func black(_ key: Int) -> Bool { [1,3,6,8,10].contains(key % 12) }
    // Diatonic positions relative to middle C.
    var position: Int {
        (pitch / 12 - 5) * 7 + [0,0,1,1,2,3,3,4,4,5,5,6][pitch % 12] + (flat ? 1 : 0)
    }
}

struct Strike: Equatable, Codable {
    var beat: Double
    var notes: [Note]
    var keys: Set<Int> { Set(notes.map(\.pitch)) }
}

struct Lesson: Equatable, Codable, Identifiable {
    var id: String
    var title: String
    var tip: String
    var strikes: [Strike]
    var meter = 4
    var bpm = 72
    var imported = false
    var parts: [Int:String]?
    var denominator: Int?
    var signature: (Int,Int) {
        let bottom = denominator ?? 4
        return (meter*bottom/4,bottom)
    }
    var bars: Int { max(1, Int((strikes.last?.beat ?? 0) / Double(meter)) + 1) }
    var pitches: [Int] { strikes.flatMap { $0.notes.map(\.pitch) } }
    var hands: Hand {
        let left = strikes.contains { $0.notes.contains(where: \.left) }
        let right = strikes.contains { $0.notes.contains { !$0.left } }
        return left && right ? .both : left ? .left : .right
    }
    var range: ClosedRange<Int> { (pitches.min() ?? 60)...(pitches.max() ?? 67) }
    var fitsCasio: Bool { range.lowerBound >= 36 && range.upperBound <= 96 }
    var level: String {
        let dense = zip(strikes, strikes.dropFirst()).contains { $1.beat - $0.beat < 0.49 }
        if dense || range.count > 26 { return "Advanced" }
        if hands == .both || range.count > 13 || strikes.contains(where: { $0.notes.count > 1 }) { return "Intermediate" }
        return "Beginner"
    }
    func selected(_ hand: Hand, bars selection: ClosedRange<Int>? = nil, part: Int? = nil) -> Lesson? {
        var copy = self
        copy.strikes = strikes.compactMap { item in
            let bar = Int(item.beat / Double(meter))
            guard selection?.contains(bar) ?? true else { return nil }
            var seen = Set<Int>()
            let notes = item.notes.filter {
                (part == nil || $0.part == part) && (hand == .both || $0.left == (hand == .left)) &&
                seen.insert($0.pitch).inserted
            }
            return notes.isEmpty ? nil : Strike(beat: item.beat - Double((selection?.lowerBound ?? 0) * meter), notes: notes)
        }
        return copy.strikes.isEmpty ? nil : copy
    }
    static let shortcuts = Array("asdfghjkl;")
    static let whites = [60,62,64,65,67,69,71,72]

    static func exercise(_ id: String, _ title: String, _ tip: String, _ sequence: [Int],
                         left: Bool = false, lengths: [Double] = [1], bass: [Int] = [],
                         intervals: [Int] = [], bpm: Int = 72) -> Lesson {
        var time = 0.0
        let fingered = sequence.allSatisfy { (0...4).contains($0) }
        let scaleFingers = [1,2,3,1,2,3,4,5]
        let events = sequence.enumerated().map { i, degree -> Strike in
            let length = lengths[i % lengths.count]
            let key = whites[degree] - (left ? 12 : 0)
            var notes = [Note(pitch: key, length: length, left: left, finger: id=="scale" ? scaleFingers[degree] : fingered ? (left ? 5-degree : degree+1) : nil)]
            if !bass.isEmpty && i.isMultiple(of: 4) {
                notes.append(Note(pitch: whites[bass[i/4 % bass.count]] - 12, length: 4, left: true))
            }
            if !intervals.isEmpty {
                let other = degree + intervals[i % intervals.count]
                notes.append(Note(pitch: whites[other], length: length, left: left, finger: other+1))
            }
            defer { time += length }
            return Strike(beat: time, notes: notes)
        }
        return Lesson(id: id, title: title, tip: tip, strikes: events, bpm: bpm)
    }

    static let studies: [Lesson] = [
        exercise("first","First steps","Find the third pair of black keys from the left on your Casio. Put your right thumb on the white key just to their left. That’s middle C, on the short line below the staff.",[0,1,2,1, 2,1,0,1, 0,2,1,2, 1,2,1,0],bpm:60),
        exercise("five","Five fingers","Rest your right hand on C through G. Finger 1 is your thumb and 5 is your little finger. Watch the notes move from a line to a space.",[0,1,2,3, 4,3,2,1, 0,2,4,3, 2,3,1,0]),
        exercise("thirds","Skipping stones","Two lines or two spaces in a row make a third. Keep your hand still and skip the finger in between.",[0,2,4,2, 1,3,1,3, 4,2,0,2, 3,1,2,0]),
        exercise("length","Slow turns","A hollow note with a stem lasts two beats. Hold it while you count one, two. Then play the two shorter notes.",[0,1,2, 3,2,1, 4,3,2, 1,2,0],lengths:[2,1,1]),
        exercise("eighth","Quick pairs","Play the two flagged notes in one beat. Count one, two-and, three, four.",[0,1,2,3,4, 3,2,1,2,0, 2,3,4,3,1, 2,1,0,1,0],lengths:[1,0.5,0.5,1,1],bpm:60),
        exercise("scale","Octave climb","Play C to C. On the way up, move your thumb under your middle finger to play F. Reverse the move on the way down.",[0,1,2,3,4,5,6,7, 7,6,5,4,3,2,1,0]),
        exercise("bass","Below middle C","Place your left little finger one octave below middle C. In bass clef the bottom line is G and the second space up is C.",[0,1,2,1, 3,4,3,2, 1,3,2,4, 3,2,1,0],left:true,bpm:60),
        exercise("bass2","Left hand skips","Use fingers 5, 3 and 1 for C, E and G. Try looking at the staff before you check the keys.",[0,2,4,2, 1,3,4,2, 0,2,1,3, 4,2,1,0],left:true),
        exercise("double","Paired notes","Notes stacked together sound at the same time. Play both keys together, then release as a pair.",[0,1,2,1, 0,2,1,0],lengths:[2],intervals:[2],bpm:60),
        exercise("fifths","Open fifths","Play C and G together, then play D and G with fingers 2 and 5. Listen for the note both pairs share.",[0,1,2,1, 0,2,1,0],lengths:[2],intervals:[4,3,2,3,4,2,3,4],bpm:64),
        exercise("anchor","The anchor","Play both C keys together. Keep the lower C held for four beats while your right hand moves. Repeat each bar.",[0,1,2,1, 2,3,4,3, 4,2,1,2, 3,2,1,0],bass:[0],bpm:52),
        exercise("together","Changing bass","Read the lower staff first. Your left hand changes on beat one while your right hand plays four notes per measure.",[0,1,2,4, 3,1,2,3, 4,3,1,2, 2,4,1,0],bass:[0,1,4,0],bpm:60)
    ]
    static func reading() -> Lesson {
        exercise("reading", "Sight-reading", "Read a new four-bar pattern. Look one note ahead and try the staff-only view.",
                 (0..<16).map { _ in Int.random(in: 0...4) }, bpm: 60)
    }
}

/// Both the track and the staff use this same quarter-note timeline.
struct Round {
    enum Phase { case ready, active, paused, finished }
    enum Result: Int { case perfect = 100, good = 65, missed = 0 }
    let lesson: Lesson
    let mode: Mode
    private(set) var bpm: Int
    private(set) var phase: Phase = .ready
    private(set) var results: [Result] = []
    private(set) var streak = 0
    private(set) var longest = 0
    private(set) var errors = 0
    private(set) var feedback = ""
    private(set) var played = Set<Int>()
    private var anchor = 0.0
    private var frozenBeat = 0.0
    private var needsRetry = false
    private var precise = true
    init(lesson: Lesson = Lesson.studies[0], mode: Mode = .learn, bpm: Int = 72) {
        self.lesson = lesson
        self.mode = mode
        self.bpm = max(30,min(200,bpm))
    }
    // A separate, read-only score cursor for worked examples. Never added to the journal.
    init(example: Lesson, step: Int) {
        self.init(lesson:example)
        results = Array(repeating:.perfect,count:step)
    }
    var index: Int { results.count }
    var target: Strike? { index < lesson.strikes.count ? lesson.strikes[index] : nil }
    var remaining: Set<Int> { (target?.keys ?? []).subtracting(played) }
    var seconds: Double { 60 / Double(bpm) }
    var currentBar: Int { Int((target ?? lesson.strikes.last)?.beat ?? 0) / lesson.meter }
    var score: Int {
        let earned = results.reduce(0) { $0 + $1.rawValue }
        return max(0, earned - (mode == .timed ? errors * 15 : 0)) / max(1,lesson.strikes.count)
    }
    var weakestBar: Int? {
        let indexed = Dictionary(grouping: results.indices, by: { Int(lesson.strikes[$0].beat)/lesson.meter })
        return indexed.keys.sorted().min { a,b in
            func average(_ bar: Int) -> Double {
                let items = indexed[bar] ?? []
                return Double(items.reduce(0) { $0 + results[$1].rawValue }) / Double(max(1,items.count))
            }
            return average(a) < average(b)
        }
    }
    func beat(_ now: Double) -> Double {
        guard phase == .active else { return frozenBeat }
        let elapsed = (now-anchor)/seconds
        return mode == .learn ? min(target?.beat ?? elapsed,elapsed) : elapsed
    }
    mutating func start(_ now: Double) {
        guard phase == .ready || phase == .paused else { return }
        if phase == .ready {
            frozenBeat = mode == .learn ? target?.beat ?? 0 : -Double(lesson.meter)
        }
        anchor = now-frozenBeat*seconds
        phase = .active
    }
    mutating func pause(_ now: Double) {
        guard phase == .active else { return }
        frozenBeat = beat(now)
        phase = .paused
    }
    mutating func tempo(_ value: Int, now: Double) {
        let position = beat(now)
        bpm = max(30,min(value,200))
        anchor = now-position*seconds
    }
    private var window: Double {
        guard let target else { return 0 }
        let gap = index+1 < lesson.strikes.count ? lesson.strikes[index+1].beat-target.beat : 1
        return min(0.22, gap*seconds*0.49)
    }
    mutating func tick(_ now: Double) {
        guard phase == .active, mode != .learn else { return }
        while let event = target {
            let late = (beat(now)-event.beat)*seconds
            if mode == .listen && late >= 0 { record(.perfect) }
            else if late > window { record(.missed) }
            else { break }
        }
    }
    mutating func press(_ pitch: Int, at now: Double) {
        if phase == .ready && mode == .learn { start(now) }
        guard phase == .active, mode != .listen else { return }
        tick(now)
        guard let event = target else { return }
        let delta = (beat(now)-event.beat)*seconds
        if mode == .timed && delta < -0.22 {
            if beat(now)>=0 { errors += 1; streak = 0; feedback = "Early" }
            return
        }
        guard event.keys.contains(pitch) else {
            errors += 1
            needsRetry = true
            streak = 0
            feedback = "Try again"
            return
        }
        played.insert(pitch)
        if mode == .timed && abs(delta)>0.09 { precise = false }
        guard remaining.isEmpty else { feedback = "Together"; return }
        record(!needsRetry && precise ? .perfect : .good)
        if mode == .learn, let next = target {
            anchor = now - max(event.beat,next.beat-0.55)*seconds
        }
    }
    private mutating func record(_ result: Result) {
        results.append(result)
        played.removeAll()
        needsRetry = false
        precise = true
        streak = result == .missed ? 0 : streak+1
        longest = max(longest,streak)
        feedback = result == .missed ? "Miss" : result == .perfect ? "Perfect" : "Good"
        if target == nil { frozenBeat = lesson.strikes.last?.beat ?? 0; phase = .finished }
    }
}

struct Keyboard {
    let whites: [Int]
    var count: Double { Double(whites.count) }
    init(_ lesson: Lesson) {
        var lo = lesson.range.lowerBound, hi = lesson.range.upperBound
        if Note.black(lo) { lo -= 1 }
        if Note.black(hi) { hi += 1 }
        while (lo...hi).filter({ !Note.black($0) }).count < 5 {
            if hi<127 { hi += 1 } else { lo -= 1 }
        }
        whites = (lo...hi).filter { !Note.black($0) }
    }
    func lane(_ pitch: Int) -> Double {
        if let i = whites.firstIndex(of:pitch) { return Double(i)+0.5 }
        return Double(whites.firstIndex(of:pitch-1) ?? 0)+1
    }
}

