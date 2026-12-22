import Foundation

/// A highlight resolved to a dictionary headword.
nonisolated struct ResolvedHighlight: Hashable, Sendable {
    /// The name of the word's note: the lemma, or its reflexive infinitive such as *lavarsi*.
    let headword: String
    let resolution: LemmaResolution
    /// The highlight as written in the source, such as *ho mangiato*.
    let formSeen: String
    let isReflexive: Bool
}

/// Small word lists the rules need. They are written in code on purpose: they are short and closed.
nonisolated enum ItalianFunctionWords {
    static let articles: Set<String> = [
        "il", "lo", "la", "i", "gli", "le", "l", "un", "uno", "una", "un'",
    ]
    /// Articles that are only articles (the others can also be pronouns).
    static let onlyArticles: Set<String> = ["il", "i", "un", "uno", "una", "l", "un'"]
    static let reflexivePronouns: Set<String> = ["mi", "ti", "si", "ci", "vi"]
    static let otherPronouns: Set<String> = ["lo", "la", "li", "le", "gli", "ne", "me", "te", "se", "ce", "ve", "glielo", "gliela"]
    static let auxiliaries: Set<String> = [
        // avere
        "ho", "hai", "ha", "abbiamo", "avete", "hanno", "avevo", "avevi", "aveva", "avevamo", "avevate", "avevano",
        "ebbi", "avesti", "ebbe", "avemmo", "aveste", "ebbero", "avrò", "avrai", "avrà", "avremo", "avrete", "avranno",
        "avrei", "avresti", "avrebbe", "avremmo", "avreste", "avrebbero", "abbia", "abbiate", "abbiano", "avessi", "avesse", "avessero",
        // essere
        "sono", "sei", "è", "siamo", "siete", "ero", "eri", "era", "eravamo", "eravate", "erano",
        "fui", "fosti", "fu", "fummo", "foste", "furono", "sarò", "sarai", "sarà", "saremo", "sarete", "saranno",
        "sarei", "saresti", "sarebbe", "saremmo", "sareste", "sarebbero", "sia", "siano", "fossi", "fosse", "fossero",
    ]
    static let articlePrefixes: Set<String> = ["l", "un", "dell", "all", "dall", "nell", "sull"]
}

nonisolated enum HighlightResolver {
    /// Resolves a highlight that is one content word, possibly with auxiliaries, pronouns or an article before it.
    /// Returns nil when the highlight has several content words (a phrase) or the dictionary has nothing for the word.
    static func resolveWord(text: String, readings: [WordReading], in dictionary: WordDictionary) -> ResolvedHighlight? {
        var hasAuxiliary = false, hasVerbPronoun = false, hasArticle = false, reflexive = false
        var content: [WordReading] = []
        for reading in readings {
            let word = reading.surface.lowercased()
            if ItalianFunctionWords.auxiliaries.contains(word), readings.count > 1 {
                hasAuxiliary = true
            } else if ItalianFunctionWords.reflexivePronouns.contains(word), readings.count > 1 {
                hasVerbPronoun = true
                reflexive = true
            } else if ItalianFunctionWords.otherPronouns.contains(word) && !ItalianFunctionWords.articles.contains(word), readings.count > 1 {
                hasVerbPronoun = true
            } else if ItalianFunctionWords.articles.contains(word), readings.count > 1 {
                hasArticle = true
            } else if let stripped = withoutArticleElision(reading), readings.count == 1 || content.isEmpty {
                hasArticle = true
                content.append(stripped)
            } else {
                content.append(reading)
            }
        }
        guard content.count == 1, var word = content.first else { return nil }

        if hasAuxiliary || hasVerbPronoun {
            word = WordReading(surface: word.surface, lemma: word.lemma, kind: .verb)
        } else if hasArticle, word.kind == nil || word.kind == .verb {
            word = WordReading(surface: word.surface, lemma: word.lemma, kind: .noun)
        }

        if let attached = attachedReflexive(word.surface, in: dictionary) {
            return result(for: attached, formSeen: text, reflexive: true, in: dictionary)
        }
        guard let resolution = LemmaResolver.resolve(word, in: dictionary) else { return nil }
        let isReflexive = reflexive && resolution.entry.kind == .verb
        return result(for: resolution, formSeen: text, reflexive: isReflexive, in: dictionary)
    }

    /// The reflexive infinitive of a headword: *lavare* becomes *lavarsi*, *porre* becomes *porsi*.
    static func reflexiveInfinitive(of infinitive: String) -> String {
        if infinitive.hasSuffix("rre") { return String(infinitive.dropLast(2)) + "si" }
        if infinitive.hasSuffix("e") { return String(infinitive.dropLast()) + "si" }
        return infinitive + "si"
    }

    // MARK: Helpers

    private static func result(for resolution: LemmaResolution, formSeen: String, reflexive: Bool,
                               in dictionary: WordDictionary) -> ResolvedHighlight {
        guard reflexive else {
            return ResolvedHighlight(headword: resolution.entry.word, resolution: resolution, formSeen: formSeen, isReflexive: false)
        }
        let headword = reflexiveInfinitive(of: resolution.entry.word)
        // When the dictionary has the reflexive verb as an entry of its own, that entry is the better source.
        if let own = dictionary.entries(word: headword).first(where: { $0.kind == .verb }) {
            let candidates = ([resolution.entry] + resolution.candidates).filter { $0 != own }
            return ResolvedHighlight(headword: headword,
                                     resolution: LemmaResolution(entry: own, candidates: candidates, sources: [.wiktionary]),
                                     formSeen: formSeen, isReflexive: true)
        }
        return ResolvedHighlight(headword: headword, resolution: resolution, formSeen: formSeen, isReflexive: true)
    }

    /// *lavarsi*, *lavarmi*: an infinitive with a reflexive pronoun attached, when the dictionary has the verb.
    static func attachedReflexive(_ surface: String, in dictionary: WordDictionary) -> LemmaResolution? {
        let word = surface.lowercased()
        for pronoun in ItalianFunctionWords.reflexivePronouns where word.hasSuffix(pronoun) && word.count > pronoun.count + 2 {
            let stem = String(word.dropLast(pronoun.count))
            guard stem.hasSuffix("r") else { continue }
            // *lavar* + *e*; for *porsi* the stem is *por* and the infinitive *porre*.
            for infinitive in [stem + "e", stem + "re"] {
                if let verb = dictionary.entries(word: infinitive).first(where: { $0.kind == .verb }) {
                    return LemmaResolution(entry: verb, candidates: [], sources: [])
                }
            }
        }
        return nil
    }

    /// *l'amico* read as one word: the word after the elided article.
    private static func withoutArticleElision(_ reading: WordReading) -> WordReading? {
        let surface = reading.surface.replacingOccurrences(of: "’", with: "'")
        guard let mark = surface.firstIndex(of: "'") else { return nil }
        let prefix = surface[..<mark].lowercased()
        guard ItalianFunctionWords.articlePrefixes.contains(prefix) else { return nil }
        let rest = String(surface[surface.index(after: mark)...])
        guard !rest.isEmpty else { return nil }
        let lemma = reading.lemma.flatMap { $0.contains("'") || $0.contains("’") ? nil : $0 }
        return WordReading(surface: rest, lemma: lemma, kind: reading.kind)
    }
}
