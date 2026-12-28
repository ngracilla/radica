import Foundation
import Testing
@testable import Radica

enum ReviewFixture {
    static let settings = SchedulerSettings(fsrs: "6", weights: [0.212, 1.2931], retention: 0.9, learningSteps: ["1m", "10m"],
                                            relearningSteps: ["10m"], dayStart: 4)

    /// A time as the history writes it, such as `2026-12-28T21:04:00-06:00`.
    static func time(_ text: String) -> (date: Date, offset: Int) {
        let line = HistoryLine(#"{"schema":"review-schema-1","type":"review","id":"x","at":"\#(text)","device":"d","sense":"s","rating":"good"}"#)!
        return (line.at, line.offset)
    }

    static func answer(_ sense: String, _ grade: Grade, _ at: String, id: String = UUID().uuidString) -> HistoryLine {
        let time = time(at)
        return HistoryLine(.review(sense: sense, grade: grade), id: id, at: time.date, offset: time.offset, device: "test")
    }

    static func sense(_ id: String, _ definition: String = "Uno.", word: String = "abc12345") -> HistoryLine {
        HistoryLine(.sense(id: id, word: word, definition: definition), at: Date(timeIntervalSince1970: 0), offset: 0, device: "test")
    }

    static func history(_ lines: [HistoryLine]) -> ReviewHistory {
        var history = ReviewHistory()
        for line in lines { history.add(line) }
        return history
    }
}

struct ReviewHistoryTests {
    private let answer = ReviewFixture.answer("s-4kd9qx", .good, "2026-12-28T21:04:00.250-06:00", id: "a1")
    private struct Failure: Error {}

    private func text(_ vault: URL) throws -> String {
        try String(contentsOf: ReviewHistoryStore.url(in: vault), encoding: .utf8)
    }

    @Test func anAnswerHasThePlannedFields() {
        #expect(answer.text == #"{"at":"2026-12-28T21:04:00.250-06:00","device":"test","exercise":"meaning","id":"a1","rating":"good","#
                + #""schema":"review-schema-1","sense":"s-4kd9qx","type":"review"}"#)
    }

    @Test func everyTypeReadsBackTheSame() {
        let definition = "Con \"virgolette\", una / barra\ne due righe."
        let lines = [answer, ReviewFixture.sense("s-aaaaaa", definition),
                     HistoryLine(.scheduler(ReviewFixture.settings), at: Date(), offset: 5400, device: "test"),
                     HistoryLine(.scheduler(Scheduler.settings), at: Date(), offset: 0, device: "test")]
        for line in lines {
            #expect(!line.text.contains("\n"))
            #expect(HistoryLine(line.text) == line)
        }
    }

    @Test func unusableAndRepeatedLinesAreSkipped() {
        let text = [answer.text, "{\"schema\":", "", answer.text,
                    answer.text.replacing("review-schema-1", with: "review-schema-2").replacing("a1", with: "a2"),
                    answer.text.replacing("\"type\":\"review\"", with: "\"type\":\"view\"").replacing("a1", with: "a3"),
                    answer.text.replacing("good", with: "great").replacing("a1", with: "a4"),
                    answer.text.replacing("a1", with: "a5")].joined(separator: "\r\n")
        #expect(ReviewHistory(text: text).lines.map(\.id) == ["a1", "a5"])
    }

    @Test func answersAreInTheOrderOfTheirTimes() {
        let history = ReviewFixture.history([
            ReviewFixture.answer("s", .easy, "2026-12-28T09:00:00-06:00", id: "c"),
            // Earlier, although its local time is later.
            ReviewFixture.answer("s", .again, "2026-12-28T10:00:00+01:00", id: "b"),
            ReviewFixture.answer("s", .hard, "2026-12-28T10:00:00+01:00", id: "a"),
        ])
        #expect(history.answers.map(\.line.id) == ["a", "b", "c"])
    }

    @Test func theLastSettingsCount() {
        var later = ReviewFixture.settings
        later.retention = 0.8
        let lines = [ReviewFixture.settings, later].map { HistoryLine(.scheduler($0), at: Date(), offset: 0, device: "test") }
        #expect(ReviewFixture.history(lines + [answer]).settings == later)
        #expect(ReviewHistory().settings == nil)
    }

    @Test func linesAreAddedAfterTheTextThatIsThere() throws {
        let vault = try makeTempVault()
        try ReviewHistoryStore.add([answer], in: vault, creating: true)
        #expect(try text(vault) == answer.text + "\n")
        // A last line without a line break, which this version cannot read.
        let old = answer.text + "\n{\"rotto\": \"è"
        try old.write(to: ReviewHistoryStore.url(in: vault), atomically: true, encoding: .utf8)
        let next = ReviewFixture.answer("s-4kd9qx", .easy, "2026-12-29T21:04:00Z")
        try ReviewHistoryStore.add([next], in: vault)
        #expect(try text(vault) == old + "\n" + next.text + "\n")
        #expect(try ReviewHistoryStore.read(in: vault).lines == [answer, next])
    }

    @Test func aMissingFileIsNotStartedByAnAnswer() throws {
        let vault = try makeTempVault()
        #expect(throws: (any Error).self) { try ReviewHistoryStore.add([answer], in: vault) }
        #expect(!ReviewHistoryStore.exists(in: vault))
        #expect(throws: (any Error).self) { try ReviewHistoryStore.read(in: vault) }
    }

    @Test func aFailedWriteLeavesTheFile() throws {
        let vault = try makeTempVault()
        try ReviewHistoryStore.add([answer], in: vault, creating: true)
        let access = ReviewHistoryStore.Access(append: { _, _, _ in throw Failure() })
        #expect(throws: Failure.self) { try ReviewHistoryStore.add([answer], in: vault, access: access) }
        #expect(try text(vault) == answer.text + "\n")
    }
}
