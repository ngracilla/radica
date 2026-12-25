import Foundation
import Testing
@testable import Radica

struct PhraseResolverTests {
    private func dictionary() throws -> WordDictionary {
        try FixtureDictionary.make([
            .init(word: "tirare", kind: "verb", auxiliary: "avere", seenAs: [("tirando", "wiktionary")]),
            .init(word: "tirare le somme", kind: "phrase", senses: ["trarre le conclusioni"]),
            .init(word: "dare", kind: "verb", auxiliary: "avere"),
            .init(word: "darsi da fare", kind: "phrase", senses: ["impegnarsi"]),
            .init(word: "rimboccare", kind: "verb", seenAs: [("rimbocco", "morphit")]),
            .init(word: "pranzo", kind: "noun"),
            .init(word: "pranzare", kind: "verb", seenAs: [("pranzo", "morphit")]),
            .init(word: "sacco", kind: "noun"),
            .init(word: "a bocca aperta", kind: "phrase", senses: ["stupito"]),
        ])
    }

    private func word(_ surface: String, _ lemma: String? = nil, _ kind: EntryKind? = nil) -> WordReading {
        WordReading(surface: surface, lemma: lemma, kind: kind)
    }

    @Test func phraseInTheDictionary() throws {
        let outcome = PhraseResolver.resolve(text: "A bocca  aperta", readings: [word("A"), word("bocca", nil, .noun), word("aperta", nil, .adjective)], in: try dictionary())
        guard case .found(let result) = outcome else { Issue.record("not found"); return }
        #expect(result.headword == "a bocca aperta")
        #expect(result.resolution.entry.kind == .phrase)
    }

    @Test func inflectedVerbPhrase() throws {
        let readings = [word("tirando", "tirare", .verb), word("le"), word("somme", nil, .noun)]
        let outcome = PhraseResolver.resolve(text: "tirando le somme", readings: readings, in: try dictionary())
        guard case .found(let result) = outcome else { Issue.record("not found"); return }
        #expect(result.headword == "tirare le somme")
        #expect(result.formSeen == "tirando le somme")
    }

    @Test func reflexiveVerbPhraseWithAttachedPronoun() throws {
        let readings = [word("darmi", nil, .verb), word("da"), word("fare", nil, .verb)]
        let outcome = PhraseResolver.resolve(text: "darmi da fare", readings: readings, in: try dictionary())
        guard case .found(let result) = outcome else { Issue.record("not found"); return }
        #expect(result.headword == "darsi da fare")
        #expect(result.isReflexive)
        #expect(result.formSeen == "darmi da fare")
    }

    @Test func reflexiveVerbPhraseNotInTheDictionaryIsUnconfirmed() throws {
        let readings = [word("mi"), word("rimbocco", "rimboccare", .verb), word("le"), word("maniche", nil, .noun)]
        let outcome = PhraseResolver.resolve(text: "mi rimbocco le maniche", readings: readings, in: try dictionary())
        #expect(outcome == .unconfirmed(headword: "rimboccarsi le maniche", formSeen: "mi rimbocco le maniche"))
    }

    @Test func nounPhraseDoesNotBecomeAnInfinitive() throws {
        let readings = [word("pranzo", nil, .noun), word("al"), word("sacco", nil, .noun)]
        let outcome = PhraseResolver.resolve(text: "pranzo al sacco", readings: readings, in: try dictionary())
        #expect(outcome == .unconfirmed(headword: "pranzo al sacco", formSeen: "pranzo al sacco"))
    }

    @Test func phraseNotInTheDictionaryKeepsItsWords() throws {
        let readings = [word("bella", nil, .adjective), word("giornata", nil, .noun)]
        #expect(PhraseResolver.resolve(text: "bella giornata", readings: readings, in: try dictionary())
                == .unconfirmed(headword: "bella giornata", formSeen: "bella giornata"))
    }

    @Test func loBeforeAVerbDoesNotHideTheVerbPhrase() throws {
        let dictionary = try FixtureDictionary.make([
            .init(word: "prendere", kind: "verb", seenAs: [("prendo", "wiktionary")]),
            .init(word: "prendere sul serio", kind: "phrase"),
        ])
        let readings = [word("lo", "il"), word("prendo", "prendere", .verb), word("sul"), word("serio", "serio", .noun)]
        guard case .found(let result) = PhraseResolver.resolve(text: "lo prendo sul serio", readings: readings, in: dictionary) else { Issue.record("not found"); return }
        #expect(result.headword == "prendere sul serio")
    }

    @Test func aPronounOfAnotherPersonKeepsThePhraseNotReflexive() throws {
        let dictionary = try FixtureDictionary.make([.init(word: "dare", kind: "verb", forms: [("present-3s", "dà")])])
        let readings = [word("mi"), word("dà", "dare", .verb), word("fastidio", nil, .noun)]
        #expect(PhraseResolver.resolve(text: "mi dà fastidio", readings: readings, in: dictionary)
                == .unconfirmed(headword: "dare fastidio", formSeen: "mi dà fastidio"))
    }

    @Test func anUnlistedPhraseKeepsItsAuxiliary() throws {
        let dictionary = try FixtureDictionary.make([.init(word: "fame", kind: "noun")])
        let readings = [word("ho", "avere", .verb), word("fame", "fame", .noun)]
        #expect(PhraseResolver.resolve(text: "ho fame", readings: readings, in: dictionary)
                == .unconfirmed(headword: "ho fame", formSeen: "ho fame"))
    }

    @Test func unknownSingleWordIsNotFound() throws {
        #expect(PhraseResolver.resolve(text: "xyzzy", readings: [word("xyzzy")], in: try dictionary()) == .notFound)
    }

    @Test func resolvesAHighlightWithAFakeTool() throws {
        struct Fake: LanguageTools {
            func readings(in sentence: String, range: Range<String.Index>) -> [WordReading] {
                [WordReading(surface: "tirando", lemma: "tirare", kind: .verb), WordReading(surface: "le", lemma: nil, kind: nil),
                 WordReading(surface: "somme", lemma: nil, kind: .noun)]
            }
        }
        let highlight = Highlight(text: "tirando le somme", sentence: "Alla fine, ==tirando le somme==, vinse.", paragraph: "", blockKind: .paragraph, blockID: nil, occurrence: 1)
        guard case .found(let result) = PhraseResolver.resolve(highlight, tools: Fake(), in: try dictionary()) else { Issue.record("not found"); return }
        #expect(result.headword == "tirare le somme")
    }

    @Test func appleToolsResolveAPhrase() throws {
        let highlight = Highlight(text: "tirando le somme", sentence: "Alla fine, ==tirando le somme==, ha deciso.", paragraph: "", blockKind: .paragraph, blockID: nil, occurrence: 1)
        let probe = try #require(highlight.plainSentenceAndRange)
        // The Simulator can lack Apple's Italian language data; check the rule only where it is installed.
        guard AppleLanguageTools().readings(in: probe.sentence, range: probe.range).first?.kind == .verb else { return }
        guard case .found(let result) = PhraseResolver.resolve(highlight, tools: AppleLanguageTools(), in: try dictionary()) else { Issue.record("not found"); return }
        #expect(result.headword == "tirare le somme")
    }
}
