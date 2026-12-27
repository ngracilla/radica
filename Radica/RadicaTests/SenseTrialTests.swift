import Testing
@testable import Radica

struct SenseTrialTests {
    private let items = ["a", "b"].map { TrialItem(id: $0, word: $0, lemma: $0, sentence: $0, senses: ["uno", "due"]) }

    private func choice(_ sense: Int) -> TrialChoice { TrialChoice(sense: sense, seconds: 2) }

    @Test func onlyJudgedSentencesAreCounted() {
        let tally = TrialTally(items: items, answers: ["a": 2],
                               results: ["a": TrialResult(italian: choice(1), both: choice(2)),
                                         "b": TrialResult(italian: choice(1), both: choice(1))])
        #expect(tally.judged == 1)
        #expect(tally.firstRight == 0)
        #expect(tally.italianRight == 0)
        #expect(tally.bothRight == 1)
    }

    @Test func noneFitsIsCountedForTheModelToo() {
        let tally = TrialTally(items: items, answers: ["a": 0, "b": 1],
                               results: ["a": TrialResult(italian: choice(0), both: nil),
                                         "b": TrialResult(italian: choice(1), both: nil)])
        #expect(tally.noneFits == 1)
        #expect(tally.italianNoneRight == 1)
        #expect(tally.italianRight == 2)
        #expect(tally.bothRun == 0)
        #expect(tally.firstRight == 1)
    }
}
