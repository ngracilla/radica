import Foundation
import Testing
@testable import Radica

struct SchedulerTests {
    private func state(_ answers: [(Grade, String)]) -> Scheduler.State? {
        Scheduler.state(answers.map { grade, at in
            let time = ReviewFixture.time(at)
            return (grade, time.date, time.offset)
        })
    }

    private func day(_ text: String) -> Int {
        let time = ReviewFixture.time(text)
        return ReviewDay.number(of: time.date, offset: time.offset)
    }

    /// Answers at noon on days counted from 1 January, a minute apart on the same day.
    private func history(_ answers: [(Int, Grade)]) -> Scheduler.State? {
        let start = ReviewFixture.time("2026-01-01T12:00:00Z").date
        return Scheduler.state(answers.enumerated().map { index, answer in
            (answer.1, start.addingTimeInterval(Double(answer.0 * 86400 + index * 60)), 0)
        })
    }

    @Test func aNewMeaningsFirstAnswer() throws {
        let at = "2026-06-01T12:00:00+02:00", time = ReviewFixture.time(at).date
        #expect(state([(.again, at)])?.due == .at(time.addingTimeInterval(60)))
        #expect(state([(.good, at)])?.due == .at(time.addingTimeInterval(600)))
        guard case .at(let hard) = try #require(state([(.hard, at)])).due else { Issue.record("Hard is not repeated the same day"); return }
        #expect(hard > time.addingTimeInterval(60) && hard < time.addingTimeInterval(600))
        #expect(state([(.easy, at)])?.due == .day(day(at) + 8))
        #expect(state([]) == nil)
    }

    struct Reference: Sendable {
        let answers: [(Int, Grade)]
        let stability: Double
        let due: Int
    }

    private static let references = [
        Reference(answers: [(0, .good), (0, .good), (2, .good), (13, .good)], stability: 46.316858440073425, due: 13 + 46),
        Reference(answers: [(0, .again), (0, .good), (0, .good), (1, .hard), (6, .good)], stability: 6.676326991106853, due: 6 + 7),
        Reference(answers: [(0, .easy), (8, .good), (50, .again), (50, .good), (53, .good)], stability: 8.225173437528266, due: 53 + 8),
        Reference(answers: [(0, .good), (0, .good), (20, .good)], stability: 32.80902069289039, due: 20 + 33),
    ]

    /// The values are those of py-fsrs 6.3.5 for the same answers.
    @Test(arguments: references)
    func agreesWithTheReference(_ reference: Reference) throws {
        let (answers, stability, due) = (reference.answers, reference.stability, reference.due)
        let state = try #require(history(answers))
        #expect(abs(state.stability - stability) < 0.0001)
        #expect(state.due == .day(day("2026-01-01T12:00:00Z") + due))
        #expect(state.count == answers.count)
    }

    @Test func theDayChangesAtFour() {
        #expect(day("2026-12-28T23:58:00-06:00") == day("2026-12-29T00:02:00-06:00"))
        #expect(day("2026-12-29T03:59:59-06:00") + 1 == day("2026-12-29T04:00:00-06:00"))
        // Before and after the clocks change.
        #expect(day("2026-03-29T01:59:00+01:00") == day("2026-03-29T03:01:00+02:00"))
        #expect(day("2026-03-28T12:00:00+01:00") + 1 == day("2026-03-29T12:00:00+02:00"))
    }

    @Test func midnightInUTCIsNotAChangeOfDay() {
        // 18:58 and 19:02 in Chicago, on both sides of midnight UTC in summer.
        let across = state([(.good, "2026-06-01T18:58:00-05:00"), (.good, "2026-06-01T19:02:00-05:00")])
        let midday = state([(.good, "2026-06-01T12:58:00-05:00"), (.good, "2026-06-01T13:02:00-05:00")])
        #expect(across?.stability == midday?.stability)
        #expect(across?.due == midday?.due)
    }

    @Test func aLateAnswerIsScheduledAsLate() throws {
        let onTime = try #require(history([(0, .easy), (8, .good)])), late = try #require(history([(0, .easy), (30, .good)]))
        #expect(late.stability > onTime.stability)
    }

    @Test func travelBetweenChicagoAndItaly() throws {
        // 21:00 on Monday in Chicago, then Tuesday afternoon in Italy: the next day, after 11 hours.
        let east = try #require(state([(.easy, "2026-06-01T21:00:00-05:00"), (.good, "2026-06-02T15:00:00+02:00")]))
        let home = try #require(state([(.easy, "2026-06-01T21:00:00-05:00"), (.good, "2026-06-02T21:00:00-05:00")]))
        #expect(east.stability == home.stability && east.due == home.due)
        // 8:00 in Italy, then 20:00 the same day in Chicago; and in March, when only Chicago has changed its clocks.
        #expect(day("2026-06-02T08:00:00+02:00") == day("2026-06-02T20:00:00-05:00"))
        #expect(day("2026-03-10T08:00:00+01:00") == day("2026-03-10T20:00:00-05:00"))
    }

    @Test func aChangeOfDayAfterTravelToTheWestCounts() throws {
        let sydney = "2026-12-28T05:00:00+11:00", evening = "2026-12-27T23:00:00-08:00", morning = "2026-12-28T04:05:00-08:00"
        let travelled = try #require(state([(.easy, sydney), (.good, evening), (.good, morning)]))
        // No day, and then one day.
        let same = try #require(history([(0, .easy), (0, .good), (1, .good)]))
        #expect(travelled.stability == same.stability)
        guard case .day(let due) = travelled.due, case .day(let expected) = same.due else { Issue.record("Not due by day"); return }
        #expect(due - day(morning) == expected - (day("2026-01-01T12:00:00Z") + 1))
    }

    @Test func eachMeaningHasItsOwnAnswersInOrder() {
        let first = [ReviewFixture.answer("a", .good, "2026-06-01T12:00:00Z"), ReviewFixture.answer("a", .good, "2026-06-01T12:10:00Z"),
                     ReviewFixture.answer("a", .again, "2026-06-04T12:00:00Z")]
        let other = ReviewFixture.answer("b", .easy, "2026-06-02T12:00:00Z")
        let states = Scheduler.states(ReviewFixture.history(first + [other]))
        #expect(states == Scheduler.states(ReviewFixture.history([other] + first.reversed())))
        #expect(states["a"]?.count == 3)
        #expect(states["b"]?.count == 1)
    }
}

struct ReviewQueueTests {
    private let rome = TimeZone(identifier: "Europe/Rome")!
    private let sentence = WordFixture.sentence("Il gatto dorme.", "gatto")

    private func items(_ ids: [String]) -> [ReviewItem] {
        ids.map { ReviewItem(id: $0, name: WordName(lemma: $0, kind: .noun), definition: "Uno.", sentences: [sentence]) }
    }
    private func queue(_ ids: [String], _ lines: [HistoryLine], at now: String) -> ReviewQueue {
        ReviewQueue(items(ids), history: ReviewFixture.history(lines), now: ReviewFixture.time(now).date, timeZone: rome)
    }
    private func waiting(_ ids: [String], _ lines: [HistoryLine], at now: String) -> [String] { queue(ids, lines, at: now).waiting.map(\.id) }
    private func answer(_ id: String, _ grade: Grade, _ at: String) -> HistoryLine { ReviewFixture.answer(id, grade, at) }

    @Test func repeatsThenDueThenNew() {
        // `late` was due before `due`; `repeated` was not known a few minutes ago; `far` is due on the 9th.
        let lines = [answer("due", .easy, "2026-05-27T12:00:00+02:00"), answer("late", .easy, "2026-05-20T12:00:00+02:00"),
                     answer("far", .easy, "2026-06-03T12:00:00+02:00"), answer("repeated", .again, "2026-06-04T11:55:00+02:00")]
        #expect(waiting(["new", "far", "due", "repeated", "late"], lines, at: "2026-06-04T12:00:00+02:00") == ["repeated", "late", "due", "new"])
    }

    @Test func dueFromTheStartOfTheDay() {
        let lines = [answer("a", .easy, "2026-05-27T22:00:00+02:00")]
        let before = queue(["a"], lines, at: "2026-06-04T03:59:00+02:00")
        #expect(before.waiting.isEmpty)
        #expect(before.next == .day(ReviewDay.number(of: ReviewFixture.time("2026-06-04T12:00:00+02:00").date, offset: 7200)))
        #expect(waiting(["a"], lines, at: "2026-06-04T04:00:00+02:00") == ["a"])
    }

    @Test func tenNewEachDayInTheOrderTheyWereSaved() {
        let ids = (0..<25).map { "n\($0)" }
        let saved = ids.map { ReviewFixture.sense($0) }
        #expect(waiting(ids.reversed(), saved, at: "2026-06-04T12:00:00+02:00") == Array(ids[..<10]))
        let some = saved + ids[..<4].map { answer($0, .easy, "2026-06-04T12:00:00+02:00") }
        #expect(waiting(ids, some, at: "2026-06-04T23:00:00+02:00") == Array(ids[4..<10]))
        // A word deleted since then was still new today.
        #expect(waiting(Array(ids[1...]), some, at: "2026-06-04T23:00:00+02:00") == Array(ids[4..<10]))
        let all = saved + ids[..<10].map { answer($0, .easy, "2026-06-04T12:00:00+02:00") }
        let done = queue(ids, all, at: "2026-06-04T23:00:00+02:00")
        #expect(done.waiting.isEmpty)
        #expect(done.next == .day(ReviewDay.number(of: ReviewFixture.time("2026-06-05T12:00:00+02:00").date, offset: 7200)))
        #expect(waiting(ids, all, at: "2026-06-05T04:00:00+02:00") == Array(ids[10..<20]))
    }

    @Test func aRepeatIsShownEarlyOnlyWhenNothingElseWaits() {
        let lines = [answer("a", .good, "2026-06-04T12:00:00+02:00")]
        #expect(waiting(["a", "new"], lines, at: "2026-06-04T12:01:00+02:00") == ["new"])
        #expect(waiting(["a"], lines, at: "2026-06-04T12:01:00+02:00") == ["a"])
    }

    @Test func onlyWhatIsInTheWordFiles() {
        let lines = [answer("gone", .easy, "2026-05-20T12:00:00+02:00")]
        #expect(queue([], lines, at: "2026-06-04T12:00:00+02:00") == ReviewQueue())
    }

    @Test func anItemNeedsAnIDADefinitionAndASentence() {
        let name = WordName(lemma: "gatto", kind: .noun)
        let second = WordFixture.sentence("Due gatti qui.", "gatti")
        let text = WordFixture.text(name, [("Uno.", [sentence, second]), ("Due.", [second])])
            .replacing("> Uno.", with: "> Uno. ^s-aaaaaa")
        let items = ReviewItem.all(in: [WordFixture.file(text)!, WordFixture.file(text, name: "copia")!])
        #expect(items.map(\.id) == ["s-aaaaaa"])
        #expect(items.first?.definition == "Uno.")
        #expect((0..<3).map { items[0].sentence(afterAnswers: $0) } == [sentence, second, sentence])
    }
}
