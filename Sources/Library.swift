import Foundation

struct Record: Codable, Equatable {
    var rounds = 0
    var bestLearn: Int?
    var bestPlay: Int?
    var bestStreak = 0
    var correct = 0
    var playedOn = Date()
    mutating func add(_ round: Round, date: Date = Date()) {
        guard round.phase == .finished, round.mode != .listen else { return }
        playedOn = date
        rounds += 1
        bestStreak = max(round.longest,bestStreak)
        if round.mode == .learn { bestLearn = max(bestLearn ?? 0, round.score) }
        else { bestPlay = max(bestPlay ?? 0,round.score) }
        correct += round.results.filter { $0 != .missed }.count
    }
}

struct Journal: Codable {
    var records = [String:Record]()
    var lastID = ""
    var days = Set<Date>()
    var runs = 0, total = 0
    mutating func save(_ round: Round, full: Bool, at date: Date = Date()) {
        guard round.phase == .finished, round.mode != .listen else { return }
        runs += 1
        days.insert(Calendar.current.startOfDay(for: date))
        total += round.results.filter { $0 != .missed }.count
        if full { records[round.lesson.id,default:Record()].add(round,date:date) }
    }
}

struct Library {
    var folder: URL
    static let local = Library(folder: FileManager.default.urls(for:.applicationSupportDirectory,in:.userDomainMask)[0]
        .appendingPathComponent("Keyline",isDirectory:true))
    var history: URL { folder.appendingPathComponent("practice.json") }
    func loadJournal() throws -> Journal {
        guard FileManager.default.fileExists(atPath:history.path) else { return Journal() }
        return try JSONDecoder().decode(Journal.self,from:Data(contentsOf:history))
    }
    func write(_ journal: Journal) throws {
        try prepare()
        try JSONEncoder().encode(journal).write(to:history,options:.atomic)
    }
    func prepare() throws {
        try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true)
    }
    func songs() throws -> [Lesson] {
        try catalog().items
    }
    func catalog() throws -> (items:[Lesson], skipped:Int) {
        try prepare()
        var items = [Lesson](), skipped = 0
        for path in try FileManager.default.contentsOfDirectory(at:folder,includingPropertiesForKeys:nil)
            where path.pathExtension=="keyline" {
            do {
                let data = try (Data(contentsOf:path) as NSData).decompressed(using:.lzfse)
                let item = try JSONDecoder().decode(Lesson.self,from:data as Data)
                guard !item.strikes.isEmpty, (1...16).contains(item.meter), item.imported,
                      item.id == path.deletingPathExtension().lastPathComponent,
                      item.strikes.allSatisfy({ !$0.notes.isEmpty && (0..<100000).contains($0.beat) }),
                      item.pitches.allSatisfy({ (0...127).contains($0) }) else { throw ScoreImport.malformed }
                items.append(item)
            } catch { skipped += 1 }
        }
        return (items.sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending },skipped)
    }
    func url(_ item: Lesson) -> URL { folder.appendingPathComponent(item.id+".keyline") }
    func store(_ item: Lesson) throws {
        try prepare()
        let data = try (JSONEncoder().encode(item) as NSData).compressed(using:.lzfse)
        try (data as Data).write(to:url(item),options:.atomic)
    }
    func remove(_ item: Lesson) throws {
        guard item.imported, UUID(uuidString:item.id) != nil else { return }
        try FileManager.default.removeItem(at:url(item))
    }
    func add(_ files: [URL], existing: [Lesson]) -> ([Lesson],[String]) {
        var added = [Lesson](), errors = [String]()
        for file in files {
            do {
                let lesson = try ScoreImport.load(file)
                if (existing+added).contains(where:{ $0.title == lesson.title && $0.strikes == lesson.strikes }) {
                    throw ImportIssue("Already in your library.")
                }
                try store(lesson)
                added.append(lesson)
            } catch { errors.append(file.lastPathComponent+" — "+error.localizedDescription) }
        }
        return (added,errors)
    }
}
