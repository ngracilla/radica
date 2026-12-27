import Foundation
import Testing
@testable import Radica

struct EnrichmentTests {
    private func dictionary() throws -> WordDictionary {
        try FixtureDictionary.make([
            .init(word: "gatto", kind: "noun", gender: "masculine", etymology: "dal latino tardo cattus",
                  senses: ["piccolo felino domestico", "persona furba"],
                  forms: [("m-pl", "gatti"), ("f-sg", "gatta"), ("strange-label", "zzz")]),
            .init(word: "mangiare", kind: "verb", auxiliary: "avere",
                  forms: [("participle-past", "mangiato"), ("gerund", "mangiando"), ("present-1s", "mangio"), ("imperfect-3p", "mangiavano")]),
            .init(word: "tirare", kind: "verb", auxiliary: "avere", seenAs: [("tirando", "wiktionary")]),
            .init(word: "tirare le somme", kind: "phrase", senses: ["trarre le conclusioni"]),
            .init(word: "vuoto", kind: "adjective", senses: ["senza contenuto"]),
        ])
    }

    private func highlight(_ text: String, _ sentence: String) -> Highlight {
        Highlight(text: text, sentence: sentence, paragraph: sentence, blockKind: .paragraph, blockID: nil, occurrence: 1)
    }

    private func word(_ surface: String, _ lemma: String? = nil, _ kind: EntryKind? = nil) -> WordReading {
        WordReading(surface: surface, lemma: lemma, kind: kind)
    }

    private func enrich(_ highlight: Highlight, _ readings: [WordReading]) throws -> Enrichment {
        let dictionary = try dictionary()
        return Enricher.make(highlight, outcome: PhraseResolver.resolve(text: highlight.text, readings: readings, in: dictionary), in: dictionary)
    }

    @Test func wordDataFromAHighlight() throws {
        let result = try enrich(highlight("gatti", "Vidi due ==gatti== sul tetto."), [word("gatti", "gatto", .noun)])
        #expect(result.status == .found)
        #expect(result.lemma == "gatto")
        #expect(result.kind == .noun)
        #expect(result.gender == "masculine")
        #expect(result.definition == "piccolo felino domestico")
        #expect(result.otherSenses == ["persona furba"])
        #expect(result.origin == "dal latino tardo cattus")
        #expect(result.formSeen == "gatti")
    }

    @Test func verbWithAuxiliaryKeepsTheFormSeen() throws {
        let result = try enrich(highlight("ho mangiato", "==ho mangiato== presto."), [word("ho", "avere", .verb), word("mangiato", "mangiare", .verb)])
        #expect(result.lemma == "mangiare")
        #expect(result.auxiliary == "avere")
        #expect(result.formSeen == "ho mangiato")
        #expect(result.example.sentence == "ho mangiato presto.")
    }

    @Test func aReflexiveVerbTakesEssere() throws {
        let dictionary = try FixtureDictionary.make([.init(word: "lavare", kind: "verb", auxiliary: "avere", seenAs: [("lavo", "morphit")])])
        let readings = [word("mi"), word("lavo", "lavare", .verb)]
        let result = Enricher.make(highlight("mi lavo", "==mi lavo=="),
                                   outcome: PhraseResolver.resolve(text: "mi lavo", readings: readings, in: dictionary), in: dictionary)
        #expect(result.lemma == "lavarsi")
        #expect(result.auxiliary == "essere")
    }

    @Test func nounFormsAreLabelledInItalian() throws {
        let result = try enrich(highlight("gatti", "==gatti=="), [word("gatti", "gatto", .noun)])
        #expect(result.forms == [WordForm(label: "femminile singolare", value: "gatta"), WordForm(label: "maschile plurale", value: "gatti")])
    }

    @Test func verbFormsAreLabelledInItalianAndInOrder() throws {
        let result = try enrich(highlight("mangio", "==mangio=="), [word("mangio", "mangiare", .verb)])
        #expect(result.forms.map(\.label) == ["gerundio", "participio passato", "presente (io)", "imperfetto (loro)"])
        #expect(result.forms.first?.value == "mangiando")
    }

    @Test func aFormWithoutALabelIsLeftOutAndAWordWithoutFormsShowsNone() throws {
        let noun = try enrich(highlight("gatti", "==gatti=="), [word("gatti", "gatto", .noun)])
        #expect(!noun.forms.contains { $0.value == "zzz" })
        let adjective = try enrich(highlight("vuoto", "==vuoto=="), [word("vuoto", nil, .adjective)])
        #expect(adjective.forms.isEmpty)
    }

    @Test func theSourceSentenceIsTheFirstExample() throws {
        let result = try enrich(highlight("gatti", "Vidi due ==gatti== sul tetto."), [word("gatti", "gatto", .noun)])
        #expect(result.example == WordExample(sentence: "Vidi due gatti sul tetto.", emphasizedText: "gatti"))
    }

    @Test func eachFieldNamesItsSource() throws {
        let result = try enrich(highlight("gatti", "==gatti=="), [word("gatti", "gatto", .noun)])
        #expect(result.sources[.lemma] == .italianWiktionary)
        #expect(result.sources[.definition] == .italianWiktionary)
        #expect(result.sources[.forms] == .italianWiktionary)
        #expect(result.sources[.origin] == .italianWiktionary)
        #expect(result.sources[.example] == .userSource)
    }

    @Test func aLemmaNamedByARuleSaysSo() throws {
        let readings = [word("tirando", "tirare", .verb), word("le"), word("somme", nil, .noun)]
        let result = try enrich(highlight("tirando le somme", "==tirando le somme=="), readings)
        #expect(result.lemma == "tirare le somme")
        #expect(result.sources[.lemma] == .appRule)
        #expect(result.sources[.origin] == nil)
    }

    @Test func anUnconfirmedPhraseHasNoDefinition() throws {
        let result = try enrich(highlight("bella giornata", "==bella giornata=="), [word("bella", nil, .adjective), word("giornata", nil, .noun)])
        #expect(result.status == .unconfirmed)
        #expect(result.lemma == "bella giornata")
        #expect(result.definition == nil)
        #expect(!result.hasDefinition)
    }

    @Test func anEntryWithoutADefinitionKeepsItsOtherData() throws {
        let dictionary = try FixtureDictionary.make([
            .init(word: "stimpare", kind: "verb", senses: [], forms: [("present-1s", "stimpo")]),
        ])
        let result = Enricher.make(highlight("stimpo", "==stimpo=="),
                                   outcome: PhraseResolver.resolve(text: "stimpo", readings: [word("stimpo")], in: dictionary),
                                   in: dictionary)
        #expect(result.status == .found)
        #expect(result.lemma == "stimpare")
        #expect(result.definition == nil)
        #expect(!result.forms.isEmpty)
        #expect(result.sources[.definition] == nil)
        #expect(result.word.partOfSpeech == .verb)
    }

    @Test func aReflexiveEntryWithoutADefinitionGivesWayToTheDefinedVerb() throws {
        let dictionary = try FixtureDictionary.make([
            .init(word: "lavare", kind: "verb", senses: ["pulire con acqua"]),
            .init(word: "lavarsi", kind: "verb", senses: []),
        ])
        let result = Enricher.make(highlight("lavarsi", "==lavarsi=="),
                                   outcome: PhraseResolver.resolve(text: "lavarsi", readings: [word("lavarsi")], in: dictionary),
                                   in: dictionary)
        #expect(result.lemma == "lavarsi")
        #expect(result.definition == "pulire con acqua")
    }

    @Test func aProposedReflexiveEntryWithoutADefinitionGivesWayToTheDefinedVerb() throws {
        let dictionary = try FixtureDictionary.make([
            .init(word: "lavare", kind: "verb", senses: ["pulire con acqua"], seenAs: [("lavo", "morphit")]),
            .init(word: "lavarsi", kind: "verb", senses: []),
        ])
        for (text, readings) in [("mi lavo", [word("mi"), word("lavo", "lavarsi", .verb)]),
                                 ("lavo", [word("lavo", "lavarsi", .verb)])] {
            let result = Enricher.make(highlight(text, "==\(text)=="),
                                       outcome: PhraseResolver.resolve(text: text, readings: readings, in: dictionary),
                                       in: dictionary)
            #expect(result.lemma == "lavarsi")
            #expect(result.definition == "pulire con acqua")
            #expect(result.auxiliary == "essere")
        }
    }

    @Test func aHighlightNotFoundKeepsItsTextAndSentence() throws {
        let result = try enrich(highlight("xyzzy", "Ecco ==xyzzy== qui."), [word("xyzzy")])
        #expect(result.status == .notFound)
        #expect(result.lemma == "xyzzy")
        #expect(result.example.sentence == "Ecco xyzzy qui.")
    }
}

struct EnrichmentWordTests {
    private func enrichment(_ text: String, _ readings: [WordReading]) throws -> Enrichment {
        let dictionary = try FixtureDictionary.make([
            .init(word: "gatto", kind: "noun", gender: "masculine", senses: ["felino", "persona furba"], forms: [("m-pl", "gatti")]),
            .init(word: "mangiare", kind: "verb", auxiliary: "avere", senses: ["nutrirsi"]),
        ])
        let highlight = Highlight(text: text, sentence: "==\(text)== qui", paragraph: "", blockKind: .paragraph, blockID: nil, occurrence: 1)
        return Enricher.make(highlight, outcome: PhraseResolver.resolve(text: text, readings: readings, in: dictionary), in: dictionary)
    }

    @Test func aFoundWordBecomesAWordForTheCard() throws {
        let word = try enrichment("gatti", [WordReading(surface: "gatti", lemma: "gatto", kind: .noun)]).word
        #expect(word.lemma == "gatto")
        #expect(word.partOfSpeech == .noun)
        #expect(word.gender == .masculine)
        #expect(word.definition == "felino")
        #expect(word.otherSenses == ["persona furba"])
        #expect(word.partOfSpeechLabel == "s.m.")
        #expect(word.examples == [WordExample(sentence: "gatti qui", emphasizedText: "gatti")])
        #expect(word.forms.map(\.value) == ["gatti"])
    }

    @Test func aVerbBecomesAVerb() throws {
        let word = try enrichment("mangio", [WordReading(surface: "mangio", lemma: "mangiare", kind: .verb)]).word
        #expect(word.partOfSpeech == .verb)
        #expect(word.gender == nil)
        #expect(word.auxiliary == "avere")
        #expect(word.partOfSpeechLabel == "v. (aus. avere)")
    }

    @Test func aWordWithoutADefinitionStillHasACard() throws {
        let unknown = try enrichment("xyzzy", [WordReading(surface: "xyzzy", lemma: nil, kind: nil)]).word
        #expect(unknown.status == .notFound)
        #expect(unknown.definition == nil)
        #expect(unknown.partOfSpeechLabel == "")
        let phrase = try enrichment("bella giornata", [WordReading(surface: "bella", lemma: nil, kind: nil), WordReading(surface: "giornata", lemma: nil, kind: nil)]).word
        #expect(phrase.status == .unconfirmed)
        #expect(phrase.definition == nil)
        #expect(phrase.partOfSpeechLabel == "loc.")
    }
}
