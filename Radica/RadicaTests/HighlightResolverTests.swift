import Foundation
import Testing
@testable import Radica

struct HighlightResolverTests {
    private func dictionary() throws -> WordDictionary {
        try FixtureDictionary.make([
            .init(word: "mangiare", kind: "verb", auxiliary: "avere", forms: [("participle-past", "mangiato")]),
            .init(word: "partire", kind: "verb", auxiliary: "essere", forms: [("participle-past", "partito")]),
            .init(word: "lavare", kind: "verb", auxiliary: "avere", seenAs: [("lavo", "morphit"), ("lavarsi", "morphit")]),
            .init(word: "gatto", kind: "noun", gender: "masculine", forms: [("m-pl", "gatti")]),
            .init(word: "amico", kind: "noun", gender: "masculine"),
            .init(word: "porre", kind: "verb", auxiliary: "avere"),
        ])
    }

    private func word(_ surface: String, _ lemma: String? = nil, _ kind: EntryKind? = nil) -> WordReading {
        WordReading(surface: surface, lemma: lemma, kind: kind)
    }

    @Test func compoundTense() throws {
        let result = HighlightResolver.resolveWord(text: "ho mangiato", readings: [word("ho", "avere", .verb), word("mangiato", "mangiare", .verb)], in: try dictionary())
        #expect(result?.headword == "mangiare")
        #expect(result?.resolution.entry.auxiliary == "avere")
        #expect(result?.formSeen == "ho mangiato")
        #expect(result?.isReflexive == false)
    }

    @Test func verbTakingEssere() throws {
        let result = HighlightResolver.resolveWord(text: "sono partito", readings: [word("sono", "essere", .verb), word("partito", "partito", .noun)], in: try dictionary())
        #expect(result?.headword == "partire")
        #expect(result?.resolution.entry.auxiliary == "essere")
    }

    @Test func reflexiveVerb() throws {
        let result = HighlightResolver.resolveWord(text: "mi lavo", readings: [word("mi", nil, nil), word("lavo", "lavare", .verb)], in: try dictionary())
        #expect(result?.headword == "lavarsi")
        #expect(result?.resolution.entry.word == "lavare")
        #expect(result?.isReflexive == true)
    }

    @Test func reflexiveInfinitiveWritten() throws {
        let result = HighlightResolver.resolveWord(text: "lavarsi", readings: [word("lavarsi", "lavarsi", .verb)], in: try dictionary())
        #expect(result?.headword == "lavarsi")
        #expect(result?.resolution.entry.word == "lavare")
    }

    @Test func reflexiveWithPronounAttached() throws {
        let result = HighlightResolver.resolveWord(text: "lavarmi", readings: [word("lavarmi", nil, nil)], in: try dictionary())
        #expect(result?.headword == "lavarsi")
    }

    @Test func articleDropped() throws {
        let result = HighlightResolver.resolveWord(text: "i gatti", readings: [word("i", nil, nil), word("gatti", "gatto", .noun)], in: try dictionary())
        #expect(result?.headword == "gatto")
        #expect(result?.isReflexive == false)
    }

    @Test func elidedArticleDropped() throws {
        let result = HighlightResolver.resolveWord(text: "l'amico", readings: [word("l'amico", nil, .noun)], in: try dictionary())
        #expect(result?.headword == "amico")
    }

    @Test func aSingleWordStillResolves() throws {
        let result = HighlightResolver.resolveWord(text: "gatti", readings: [word("gatti", "gatto", .noun)], in: try dictionary())
        #expect(result?.headword == "gatto")
        #expect(result?.formSeen == "gatti")
    }

    @Test func severalContentWordsAreAPhraseNotAWord() throws {
        let readings = [word("ho", nil, .verb), word("mangiato", "mangiare", .verb), word("gatti", "gatto", .noun)]
        #expect(HighlightResolver.resolveWord(text: "ho mangiato gatti", readings: readings, in: try dictionary()) == nil)
    }

    private func pronounDictionary() throws -> WordDictionary {
        try FixtureDictionary.make([
            .init(word: "piacere", kind: "verb", auxiliary: "essere", forms: [("present-3s", "piace"), ("participle-past", "piaciuto")]),
            .init(word: "andare", kind: "verb", auxiliary: "essere", forms: [("present-1s", "vado")]),
            .init(word: "chiamare", kind: "verb", auxiliary: "avere", forms: [("present-1s", "chiamo")]),
            .init(word: "lavare", kind: "verb", auxiliary: "avere", forms: [("present-1s", "lavo"), ("present-3p", "lavano")]),
            .init(word: "portare", kind: "verb", auxiliary: "avere", forms: [("present-1s", "porto")]),
            .init(word: "porto", kind: "noun", gender: "masculine"),
            .init(word: "studente", kind: "noun", gender: "masculine"),
            .init(word: "fame", kind: "noun", gender: "feminine"),
            .init(word: "pentirsi", kind: "verb", forms: [("participle-past", "pentito")], seenAs: [("pentita", "wiktionary")]),
        ])
    }

    private func resolve(_ text: String, _ readings: [WordReading]) throws -> ResolvedHighlight? {
        HighlightResolver.resolveWord(text: text, readings: readings, in: try pronounDictionary())
    }

    @Test(arguments: [("mi", "piace", "piacere"), ("ci", "vado", "andare"), ("ti", "chiamo", "chiamare")])
    func aPronounOfAnotherPersonIsNotReflexive(pronoun: String, verb: String, headword: String) throws {
        let result = try resolve("\(pronoun) \(verb)", [word(pronoun), word(verb, headword, .verb)])
        #expect(result?.headword == headword)
        #expect(result?.isReflexive == false)
    }

    @Test(arguments: [("mi", "lavo"), ("si", "lavano")])
    func aPronounOfTheSamePersonIsReflexive(pronoun: String, verb: String) throws {
        let result = try resolve("\(pronoun) \(verb)", [word(pronoun), word(verb, "lavare", .verb)])
        #expect(result?.headword == "lavarsi")
    }

    @Test func theAuxiliaryGivesThePerson() throws {
        let result = try resolve("mi è piaciuto", [word("mi"), word("è"), word("piaciuto", "piacere", .verb)])
        #expect(result?.headword == "piacere")
    }

    @Test func loBeforeAVerbIsAPronoun() throws {
        let result = try resolve("lo porto", [word("lo", "il"), word("porto", "porto", .noun)])
        #expect(result?.headword == "portare")
    }

    @Test func loBeforeItsOwnSpellingsIsAnArticle() throws {
        let result = try resolve("lo studente", [word("lo", "il"), word("studente", "studente", .noun)])
        #expect(result?.headword == "studente")
    }

    @Test func anAuxiliaryBeforeANounIsNotAVerb() throws {
        #expect(try resolve("ho fame", [word("ho", "avere", .verb), word("fame", "fame", .noun)]) == nil)
    }

    @Test func aReflexiveEntryKeepsOneSuffix() throws {
        let result = try resolve("si è pentita", [word("si"), word("è"), word("pentita", "pentire", .verb)])
        #expect(result?.headword == "pentirsi")
    }

    @Test func reflexiveInfinitiveEndings() {
        #expect(HighlightResolver.reflexiveInfinitive(of: "pentirsi") == "pentirsi")
        #expect(HighlightResolver.reflexiveInfinitive(of: "lavare") == "lavarsi")
        #expect(HighlightResolver.reflexiveInfinitive(of: "porre") == "porsi")
        #expect(HighlightResolver.reflexiveInfinitive(of: "trarre") == "trarsi")
        #expect(HighlightResolver.reflexiveInfinitive(of: "vestire") == "vestirsi")
    }
}
