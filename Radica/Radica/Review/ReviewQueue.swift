import Foundation

/// A meaning that can be reviewed: chosen by the user, with an id and a sentence.
nonisolated struct ReviewItem: Identifiable, Hashable, Sendable {
    /// The id of the meaning.
    let id: String
    let name: WordName
    let definition: String
    let sentences: [SavedSentence]

    /// The meanings in the word files that can be reviewed, each id once.
    static func all(in files: [WordFile]) -> [ReviewItem] {
        var seen: Set<String> = []
        return files.flatMap { file in
            file.meanings.compactMap { meaning in
                guard let id = meaning.id, !meaning.definition.isEmpty, !meaning.sentences.isEmpty, seen.insert(id).inserted else { return nil }
                return ReviewItem(id: id, name: file.name, definition: meaning.definition, sentences: meaning.sentences)
            }
        }
    }

    /// Another sentence each time, in turn.
    func sentence(afterAnswers count: Int) -> SavedSentence { sentences[count % sentences.count] }
}

/// What is waiting to be reviewed at one moment.
nonisolated struct ReviewQueue: Hashable, Sendable {
    static let newEachDay = 10
    /// Repeats due this soon are shown early when nothing else is waiting.
    static let early: TimeInterval = 20 * 60

    private(set) var waiting: [ReviewItem] = []
    /// When there is something to review again; nil when something is waiting, or there is nothing to review.
    private(set) var next: DueTime?

    init() {}

    init(_ items: [ReviewItem], history: ReviewHistory, now: Date, timeZone: TimeZone) {
        let states = Scheduler.states(history)
        let today = ReviewDay.number(of: now, in: timeZone)
        var repeats: [(at: Date, item: ReviewItem)] = [], later: [(at: Date, item: ReviewItem)] = []
        var due: [(day: Int, last: Date, item: ReviewItem)] = []
        var new: [ReviewItem] = []
        var nextDay: Int?
        for item in items {
            guard let state = states[item.id] else {
                new.append(item)
                continue
            }
            switch state.due {
            case .at(let date) where date <= now: repeats.append((date, item))
            case .at(let date): later.append((date, item))
            case .day(let day) where day <= today: due.append((day, state.lastAnswer, item))
            case .day(let day): nextDay = min(day, nextDay ?? day)
            }
        }
        // New ones in the order their meanings were saved.
        let order = Dictionary(history.senses.enumerated().map { ($0.element.id, $0.offset) }) { first, _ in first }
        new = new.enumerated().sorted {
            (order[$0.element.id] ?? .max, $0.offset) < (order[$1.element.id] ?? .max, $1.offset)
        }.map(\.element)
        let left = max(0, Self.newEachDay - states.values.count { $0.firstDay == today })

        waiting = repeats.sorted { $0.at < $1.at }.map(\.item)
            + due.sorted { ($0.day, $0.last) < ($1.day, $1.last) }.map(\.item) + new.prefix(left)
        guard waiting.isEmpty else { return }
        later.sort { $0.at < $1.at }
        waiting = later.filter { $0.at <= now.addingTimeInterval(Self.early) }.map(\.item)
        guard waiting.isEmpty else { return }
        if new.count > left { nextDay = min(today + 1, nextDay ?? today + 1) }
        next = later.first.map { .at($0.at) } ?? nextDay.map { .day($0) }
    }
}
