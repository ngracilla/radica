import Foundation
import FSRS

/// When a meaning is due again.
nonisolated enum DueTime: Hashable, Sendable {
    /// After some minutes.
    case at(Date)
    /// From the start of a day, by its number.
    case day(Int)
}

/// The days of review. They change at 4 in the morning, local time, and are numbered.
nonisolated enum ReviewDay {
    static let start = 4

    /// The day of a moment, where the time differs from UTC by `offset` seconds.
    static func number(of date: Date, offset: Int) -> Int {
        Int(((date.timeIntervalSince1970 + Double(offset - start * 3600)) / 86400).rounded(.down))
    }

    static func number(of date: Date, in timeZone: TimeZone) -> Int {
        number(of: date, offset: timeZone.secondsFromGMT(for: date))
    }
}

/// Works out from its answers when a meaning is due. The only place that uses the FSRS package.
nonisolated enum Scheduler {
    struct State: Hashable, Sendable {
        let due: DueTime
        let lastAnswer: Date
        let firstDay: Int
        let count: Int
        /// The number of days in which the chance of remembering falls to 90%.
        let stability: Double
    }

    static let settings = SchedulerSettings(fsrs: "6", weights: FSRSDefaults.defaultWv6, retention: 0.9, learningSteps: ["1m", "10m"],
                                            relearningSteps: ["10m"], dayStart: ReviewDay.start)

    private static let fsrs = FSRS(parameters: FSRSParameters(
        requestRetention: settings.retention, w: settings.weights, enableFuzz: false, enableShortTerm: true,
        learningSteps: settings.learningSteps, relearningSteps: settings.relearningSteps))

    /// The state of each meaning with an answer, by its id.
    static func states(_ history: ReviewHistory) -> [String: State] {
        Dictionary(grouping: history.answers, by: \.sense).compactMapValues { answers in
            state(answers.map { ($0.grade, $0.line.at, $0.line.offset) })
        }
    }

    /// `answers` are in the order they were given. Nil when there are none.
    static func state(_ answers: [(grade: Grade, at: Date, offset: Int)]) -> State? {
        // The package counts days by midnight UTC, so it is given noon of days counted here.
        func noon(_ count: Int) -> Date { Date(timeIntervalSince1970: Double(count) * 86400 + 43200) }
        guard let first = answers.first else { return nil }
        let firstDay = ReviewDay.number(of: first.at, offset: first.offset)
        var card = FSRSDefaults().createEmptyCard(now: noon(firstDay))
        var count = firstDay, previous = firstDay
        var due = DueTime.day(firstDay)
        for answer in answers {
            let day = ReviewDay.number(of: answer.at, offset: answer.offset)
            // After travel to the west a later answer can be on an earlier day.
            count += max(0, day - previous)
            previous = day
            guard let next = try? fsrs.next(card: card, now: noon(count), grade: rating(answer.grade)).card else { continue }
            card = next
            due = next.scheduledDays >= 1 ? .day(day + Int(next.scheduledDays))
                : .at(answer.at.addingTimeInterval(next.due.timeIntervalSince(noon(count))))
        }
        return State(due: due, lastAnswer: answers.last?.at ?? first.at, firstDay: firstDay, count: answers.count, stability: card.stability)
    }

    private static func rating(_ grade: Grade) -> Rating {
        switch grade {
        case .again: .again
        case .hard: .hard
        case .good: .good
        case .easy: .easy
        }
    }
}
