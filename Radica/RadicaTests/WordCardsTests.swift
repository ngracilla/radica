import Foundation
import Testing
@testable import Radica

struct WordCardsTests {
    private func highlight(_ text: String, _ sentence: String, block: String? = nil) -> Highlight {
        Highlight(text: text, sentence: sentence, paragraph: sentence, blockKind: .paragraph, blockID: block, occurrence: 1)
    }

    private func enrichment(_ highlight: Highlight, lemma: String, kind: EntryKind? = .verb,
                            status: EnrichmentStatus = .found) -> Enrichment {
        Enrichment(status: status, lemma: lemma, kind: kind, gender: nil, auxiliary: nil,
                   definition: status == .found ? "definizione" : nil, otherSenses: [], forms: [], origin: nil,
                   candidates: [], formSeen: highlight.text,
                   example: WordExample(sentence: highlight.plainSentence, emphasizedText: highlight.text), sources: [:])
    }

    private func source(_ name: String, changed: TimeInterval, _ highlights: [Highlight]) -> Source {
        Source(note: VaultNote(url: URL(filePath: "/vault/sources/\(name).md"), path: "sources/\(name).md"),
               highlights: highlights, state: .ready, modified: Date(timeIntervalSince1970: changed))
    }

    @Test func formsOfOneVerbShareACard() {
        let first = highlight("aggiorno", "Ti ==aggiorno== domani.")
        let second = highlight("aggiornare", "Devo ==aggiornare== il telefono.")
        let words = WordCards.build([source("a", changed: 2, [first]), source("b", changed: 1, [second])],
                                    enrichments: [first: enrichment(first, lemma: "aggiornare"),
                                                  second: enrichment(second, lemma: "aggiornare")])
        #expect(words.map(\.lemma) == ["aggiornare"])
        #expect(words.first?.examples.map(\.notePath) == ["sources/a.md", "sources/b.md"])
    }

    @Test func theSameLemmaAsVerbAndNounMakesTwoCards() {
        let verb = highlight("potere", "Vorrei ==potere==.")
        let noun = highlight("poteri", "I ==poteri== forti.")
        let words = WordCards.build([source("a", changed: 1, [verb, noun])],
                                    enrichments: [verb: enrichment(verb, lemma: "potere"),
                                                  noun: enrichment(noun, lemma: "potere", kind: .noun)])
        #expect(words.count == 2)
        #expect(Set(words.map(\.id)).count == 2)
    }

    @Test func unconfirmedAndNotFoundHaveCards() {
        let phrase = highlight("tirare tardi", "Abbiamo ==tirare tardi==.")
        let unknown = highlight("xyzzy", "Ecco ==xyzzy==.")
        let words = WordCards.build([source("a", changed: 1, [phrase, unknown])],
                                    enrichments: [phrase: enrichment(phrase, lemma: "tirare tardi", kind: .phrase, status: .unconfirmed),
                                                  unknown: enrichment(unknown, lemma: "xyzzy", kind: nil, status: .notFound)])
        #expect(words.map(\.status) == [.unconfirmed, .notFound])
        #expect(words.allSatisfy { $0.definition == nil && $0.examples.count == 1 })
    }

    @Test func recentlyChangedSourcesComeFirstThenPathThenPosition() {
        let highlights = ["uno", "due", "tre", "quattro"].map { highlight($0, "==\($0)==") }
        let enrichments = Dictionary(uniqueKeysWithValues: highlights.map { ($0, enrichment($0, lemma: $0.text)) })
        let words = WordCards.build([
            source("old", changed: 1, [highlights[0]]),
            source("b", changed: 5, [highlights[1]]),
            source("a", changed: 5, [highlights[2], highlights[3]]),
        ], enrichments: enrichments)
        #expect(words.map(\.lemma) == ["tre", "quattro", "due", "uno"])
    }

    @Test func aRepeatedSentenceIsShownOnce() {
        let first = highlight("gatto", "Il ==gatto== dorme.", block: "p1")
        var again = first
        again.occurrenceInSentence = 2
        let words = WordCards.build([source("a", changed: 1, [first, again])],
                                    enrichments: [first: enrichment(first, lemma: "gatto"), again: enrichment(again, lemma: "gatto")])
        #expect(words.first?.examples.count == 1)
    }

    @Test func theSameSentenceInTwoSourcesKeepsBoth() {
        let one = highlight("gatto", "Il ==gatto== dorme.", block: "p1")
        let words = WordCards.build([source("a", changed: 2, [one]), source("b", changed: 1, [one])],
                                    enrichments: [one: enrichment(one, lemma: "gatto")])
        #expect(words.first?.examples.map(\.notePath) == ["sources/a.md", "sources/b.md"])
    }

    @Test func aHighlightWithoutAResultIsLeftOut() {
        let one = highlight("gatto", "==gatto==")
        #expect(WordCards.build([source("a", changed: 1, [one])], enrichments: [:]).isEmpty)
    }

    @Test func theMarkedOccurrenceIsTheOneEmphasized() throws {
        let second = Highlight(text: "porta", sentence: "La porta che lui ==porta== è pesante.", paragraph: "",
                               blockKind: .paragraph, blockID: nil, occurrence: 1)
        let example = Enricher.make(second, outcome: .notFound, in: try FixtureDictionary.make([])).example
        let range = try #require(example.emphasizedRange)
        #expect(example.sentence[..<range.lowerBound] == "La porta che lui ")
    }
}
