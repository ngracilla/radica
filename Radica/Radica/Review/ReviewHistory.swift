import Foundation

/// How well the user remembered a meaning, by its name in the history.
nonisolated enum Grade: String, CaseIterable, Sendable {
    case again, hard, good, easy
}

/// What the due dates are calculated with, as the history records it.
nonisolated struct SchedulerSettings: Codable, Hashable, Sendable {
    var fsrs: String
    var weights: [Double]
    var retention: Double
    var learningSteps: [String]
    var relearningSteps: [String]
    /// The hour at which the day changes.
    var dayStart: Int
}

/// One line of the history.
nonisolated struct HistoryLine: Hashable, Sendable {
    enum Content: Hashable, Sendable {
        /// An answer.
        case review(sense: String, grade: Grade)
        /// A meaning that got an id.
        case sense(id: String, word: String, definition: String)
        case scheduler(SchedulerSettings)
    }

    static let schema = "review-schema-1"

    let id: String
    let at: Date
    /// The difference from UTC where the line was written, in seconds.
    let offset: Int
    let device: String
    let content: Content

    init(_ content: Content, id: String = UUID().uuidString.lowercased(), at: Date, offset: Int, device: String) {
        self.id = id
        // As exact as the file, so that a line is the same after it is read back.
        self.at = Date(timeIntervalSince1970: (at.timeIntervalSince1970 * 1000).rounded() / 1000)
        self.offset = offset
        self.device = device
        self.content = content
    }

    private struct Fields: Codable {
        var schema: String?
        var type: String?
        var id: String?
        var at: String?
        var device: String?
        var sense: String?
        var rating: String?
        var exercise: String?
        var word: String?
        var definition: String?
        var fsrs: String?
        var weights: [Double]?
        var retention: Double?
        var learning_steps: [String]?
        var relearning_steps: [String]?
        var day_start: Int?
    }

    /// Nil when the line is damaged, or has a schema or type that this version does not know.
    init?(_ text: some StringProtocol) {
        guard let fields = try? JSONDecoder().decode(Fields.self, from: Data(text.utf8)), fields.schema == Self.schema,
              let id = fields.id, !id.isEmpty, let time = fields.at.flatMap(Self.time), let device = fields.device else { return nil }
        let content: Content
        switch fields.type {
        case "review":
            guard let sense = fields.sense, let grade = fields.rating.flatMap(Grade.init(rawValue:)) else { return nil }
            content = .review(sense: sense, grade: grade)
        case "sense":
            guard let sense = fields.sense, let word = fields.word, let definition = fields.definition else { return nil }
            content = .sense(id: sense, word: word, definition: definition)
        case "scheduler":
            guard let fsrs = fields.fsrs, let weights = fields.weights, let retention = fields.retention,
                  let learning = fields.learning_steps, let relearning = fields.relearning_steps,
                  let dayStart = fields.day_start else { return nil }
            content = .scheduler(SchedulerSettings(fsrs: fsrs, weights: weights, retention: retention, learningSteps: learning,
                                                   relearningSteps: relearning, dayStart: dayStart))
        default:
            return nil
        }
        self.init(content, id: id, at: time.date, offset: time.offset, device: device)
    }

    /// The line as JSON, without a line break.
    var text: String {
        var fields = Fields(schema: Self.schema, id: id, at: Self.text(at, offset: offset), device: device)
        switch content {
        case .review(let sense, let grade):
            (fields.type, fields.sense, fields.rating, fields.exercise) = ("review", sense, grade.rawValue, "meaning")
        case .sense(let id, let word, let definition):
            (fields.type, fields.sense, fields.word, fields.definition) = ("sense", id, word, definition)
        case .scheduler(let settings):
            (fields.type, fields.fsrs, fields.weights, fields.retention) = ("scheduler", settings.fsrs, settings.weights, settings.retention)
            (fields.learning_steps, fields.relearning_steps) = (settings.learningSteps, settings.relearningSteps)
            fields.day_start = settings.dayStart
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return (try? encoder.encode(fields)).map { String(decoding: $0, as: UTF8.self) } ?? ""
    }

    /// Local time with its difference from UTC, such as `2026-12-28T21:04:00.000-06:00`.
    private static func text(_ date: Date, offset: Int) -> String {
        // The format cuts off instead of rounding, which can lose a millisecond.
        date.addingTimeInterval(0.0001).formatted(Date.ISO8601FormatStyle(includingFractionalSeconds: true,
                                               timeZone: TimeZone(secondsFromGMT: offset) ?? .gmt).timeZoneSeparator(.colon))
    }

    private static func time(_ text: String) -> (date: Date, offset: Int)? {
        guard let date = (try? Date.ISO8601FormatStyle(includingFractionalSeconds: true).parse(text))
                ?? (try? Date.ISO8601FormatStyle().parse(text)) else { return nil }
        if text.hasSuffix("Z") { return (date, 0) }
        guard let zone = text.firstMatch(of: /([+-])(\d\d):?(\d\d)$/), let hours = Int(zone.2), let minutes = Int(zone.3) else { return nil }
        return (date, (zone.1 == "-" ? -1 : 1) * (hours * 3600 + minutes * 60))
    }
}

/// The lines of `reviews.jsonl` that this version can use, each once, in the order of the file.
nonisolated struct ReviewHistory: Hashable, Sendable {
    private(set) var lines: [HistoryLine] = []
    private var ids: Set<String> = []

    init() {}

    init(text: String) {
        for line in text.split(whereSeparator: \.isNewline) { HistoryLine(line).map { add($0) } }
    }

    mutating func add(_ line: HistoryLine) {
        if ids.insert(line.id).inserted { lines.append(line) }
    }

    /// The answers in the order they were given.
    var answers: [(sense: String, grade: Grade, line: HistoryLine)] {
        lines.compactMap { line in
            if case .review(let sense, let grade) = line.content { (sense, grade, line) } else { nil }
        }.sorted { ($0.line.at, $0.line.id) < ($1.line.at, $1.line.id) }
    }

    /// The meanings that got an id, in the order of the file.
    var senses: [(id: String, word: String, definition: String)] {
        lines.compactMap { if case .sense(let id, let word, let definition) = $0.content { (id, word, definition) } else { nil } }
    }

    /// The settings recorded last.
    var settings: SchedulerSettings? {
        lines.last { if case .scheduler = $0.content { true } else { false } }.flatMap {
            if case .scheduler(let settings) = $0.content { settings } else { nil }
        }
    }
}

/// Reads `reviews.jsonl` at the top of the vault, and adds lines to it. It never changes a line.
nonisolated enum ReviewHistoryStore {
    static let fileName = "reviews.jsonl"

    /// The file operations, so tests can make them fail.
    struct Access: Sendable {
        var read: @Sendable (URL) throws -> String = { try VaultFiles.read($0) }
        var append: @Sendable (String, URL, Bool) throws -> Void = { try VaultFiles.append($0, to: $1, creating: $2) }
    }

    static func url(in vault: URL) -> URL { vault.appending(path: fileName, directoryHint: .notDirectory) }

    static func exists(in vault: URL) -> Bool { FileManager.default.fileExists(atPath: url(in: vault).path) }

    static func read(in vault: URL, access: Access = Access()) throws -> ReviewHistory {
        ReviewHistory(text: try access.read(url(in: vault)))
    }

    /// Without `creating`, a file that has gone is an error, so that no answer starts a second history.
    static func add(_ lines: [HistoryLine], in vault: URL, creating: Bool = false, access: Access = Access()) throws {
        guard !lines.isEmpty else { return }
        try access.append(lines.map { $0.text + "\n" }.joined(), url(in: vault), creating)
    }
}
