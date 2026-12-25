import Foundation
import Testing
@testable import Radica

struct LemmaResolverTests {
    private func dictionary() throws -> WordDictionary {
        try FixtureDictionary.make([
            .init(word: "gatto", kind: "noun", forms: [("m-pl", "gatti")]),
            .init(word: "mangiare", kind: "verb", forms: [("participle-past", "mangiato")]),
            .init(word: "ripresa", kind: "noun"),
            .init(word: "riprendere", kind: "verb", forms: [("participle-past", "ripreso")], seenAs: [("ripresa", "wiktionary")]),
            .init(word: "bello", kind: "adjective", seenAs: [("belli", "morphit")]),
        ])
    }

    @Test func proposalConfirmed() throws {
        let result = LemmaResolver.resolve(WordReading(surface: "gatti", lemma: "gatto", kind: .noun), in: try dictionary())
        #expect(result?.entry.word == "gatto")
        #expect(result?.candidates.isEmpty == true)
    }

    @Test func proposalRejectedWhenTheDictionaryHasOneCandidate() throws {
        let result = LemmaResolver.resolve(WordReading(surface: "mangiato", lemma: "mangiato", kind: .verb), in: try dictionary())
        #expect(result?.entry.word == "mangiare")
    }

    @Test func proposalWithoutAnyReading() throws {
        let result = LemmaResolver.resolve(WordReading(surface: "belli", lemma: nil, kind: nil), in: try dictionary())
        #expect(result?.entry.word == "bello")
        #expect(result?.sources == [.morphit])
    }

    @Test func severalCandidatesUseTheProposal() throws {
        let result = LemmaResolver.resolve(WordReading(surface: "ripresa", lemma: "riprendere", kind: nil), in: try dictionary())
        #expect(result?.entry.word == "riprendere")
        #expect(result?.candidates.map(\.word) == ["ripresa"])
    }

    @Test func nounReadingKeepsTheNounAndTheVerbAsCandidate() throws {
        let result = LemmaResolver.resolve(WordReading(surface: "ripresa", lemma: "riprendere", kind: .noun), in: try dictionary())
        #expect(result?.entry.word == "ripresa")
        #expect(result?.candidates.map(\.word) == ["riprendere"])
    }

    @Test func verbReadingUsesTheVerb() throws {
        let result = LemmaResolver.resolve(WordReading(surface: "ripresa", lemma: nil, kind: .verb), in: try dictionary())
        #expect(result?.entry.word == "riprendere")
    }

    @Test func unknownWordHasNoResolution() throws {
        #expect(LemmaResolver.resolve(WordReading(surface: "xyzzy", lemma: "xyzzy", kind: nil), in: try dictionary()) == nil)
    }

    @Test func theHighlightIsFoundInItsSentenceFromTheMarks() throws {
        let highlight = Highlight(text: "casa", sentence: "La casa e ==casa== mia.", paragraph: "", blockKind: .paragraph, blockID: nil, occurrence: 1)
        let found = try #require(highlight.plainSentenceAndRange)
        #expect(found.sentence == "La casa e casa mia.")
        #expect(found.sentence.distance(from: found.sentence.startIndex, to: found.range.lowerBound) == 10)
    }

    @Test func appleToolsReadAnItalianSentence() throws {
        let sentence = "I gatti mangiano il pesce."
        let range = try #require(sentence.range(of: "gatti"))
        let reading = try #require(AppleLanguageTools().readings(in: sentence, range: range).first)
        #expect(reading.surface == "gatti")
        // The Simulator can lack Apple's Italian language data; check the reading only where it is installed.
        guard reading.kind != nil || reading.lemma != nil else { return }
        #expect(reading.kind == .noun)
        #expect(reading.lemma?.lowercased() == "gatto")
    }
}
