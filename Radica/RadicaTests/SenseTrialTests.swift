import Foundation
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

    /// An answer is a definition's number, so it must not carry over to other definitions.
    @Test func otherDefinitionsMakeAnotherItem() throws {
        let highlight = Highlight(text: "diede", sentence: "Lei mi ==diede== la colpa.", paragraph: "",
                                  blockKind: .paragraph, blockID: nil, occurrence: 1)
        let source = Source(note: VaultNote(url: URL(filePath: "/vault/sources/Pagina.md"), path: "sources/Pagina.md"),
                            highlights: [highlight], state: .ready)
        func id(lemma: String, _ senses: [String]) throws -> String {
            let data = Enrichment(status: .found, lemma: lemma, kind: .verb, gender: nil, auxiliary: nil,
                                  definition: senses[0], otherSenses: Array(senses.dropFirst()), forms: [], origin: nil,
                                  candidates: [], formSeen: "diede",
                                  example: WordExample(sentence: "Lei mi diede la colpa.", emphasizedText: "diede"), sources: [:])
            return try #require(TrialItem.items(from: [source], enrichments: [highlight: data]).first).id
        }
        let before = try id(lemma: "dare", ["uno", "due"])
        #expect(try id(lemma: "dare", ["uno", "due"]) == before)
        #expect(try id(lemma: "dare", ["due", "uno"]) != before)
        #expect(try id(lemma: "dare", ["uno", "due", "tre"]) != before)
        #expect(try id(lemma: "diede", ["uno", "due"]) != before)
    }
}
