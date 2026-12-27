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
    /// The persons each reflexive pronoun can stand for: 1 to 3 singular, 4 to 6 plural.
    static let reflexivePersons: [String: Set<Int>] = ["mi": [1], "ti": [2], "si": [3, 6], "ci": [4], "vi": [5]]
    static let reflexivePronouns = Set(reflexivePersons.keys)
    static let otherPronouns: Set<String> = ["lo", "la", "li", "le", "gli", "ne", "me", "te", "se", "ce", "ve", "glielo", "gliela"]

    /// The forms of *avere* and *essere* used as auxiliaries, with the persons each can be.
    static let auxiliaryPersons: [String: Set<Int>] = {
        // Each line holds one tense, from the first person singular to the third person plural.
        let tenses = [
            "ho hai ha abbiamo avete hanno", "avevo avevi aveva avevamo avevate avevano",
            "ebbi avesti ebbe avemmo aveste ebbero", "avrò avrai avrà avremo avrete avranno",
            "avrei avresti avrebbe avremmo avreste avrebbero", "abbia abbia abbia abbiamo abbiate abbiano",
            "avessi avessi avesse avessimo aveste avessero",
            "sono sei è siamo siete sono", "ero eri era eravamo eravate erano",
            "fui fosti fu fummo foste furono", "sarò sarai sarà saremo sarete saranno",
            "sarei saresti sarebbe saremmo sareste sarebbero", "sia sia sia siamo siate siano",
            "fossi fossi fosse fossimo foste fossero",
        ]
        var result: [String: Set<Int>] = [:]
        for tense in tenses {
            for (index, form) in tense.split(separator: " ").enumerated() {
                result[String(form), default: []].insert(index + 1)
            }
        }
        return result
    }()
    static let auxiliaries = Set(auxiliaryPersons.keys)

    static let articlePrefixes: Set<String> = ["l", "un", "dell", "all", "dall", "nell", "sull"]

    /// Whether `word`, written before `next`, is a pronoun that is not reflexive.
    /// *Lo* and *gli* are articles only before some spellings (*lo studente*, *gli amici*), so elsewhere they are pronouns.
    static func isOtherPronoun(_ word: String, before next: String?) -> Bool {
        guard otherPronouns.contains(word) else { return false }
        guard articles.contains(word) else { return true }
        guard word == "lo" || word == "gli", let next = next?.lowercased() else { return false }
        return !takesLo(next) && !(word == "gli" && next == "dei")
    }

    /// The definite article with `form`: *il bosco*, *l'amico*, *gli studenti*.
    static func withArticle(_ form: String, gender: Gender, isPlural: Bool) -> String {
        let (first, second) = initials(form)
        // *Lo iato*, *la iena*: an *i* before a vowel takes no *l'*.
        let elides = (vowels.contains(first) || first == "h") && !(first == "i" && vowels.contains(second))
        switch (gender, isPlural) {
        case (.masculine, false): return elides ? "l'\(form)" : takesLo(form) ? "lo \(form)" : "il \(form)"
        case (.masculine, true):
            let isDei = form.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil) == "dei"
            return takesLo(form) || isDei ? "gli \(form)" : "i \(form)"
        case (.feminine, false): return elides ? "l'\(form)" : "la \(form)"
        case (.feminine, true): return "le \(form)"
        }
    }

    private static let vowels = "aeiou"

    private static func initials(_ word: String) -> (Character, Character) {
        let letters = Array(word.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil).prefix(2))
        return (letters.first ?? " ", letters.count > 1 ? letters[1] : " ")
    }

    /// Whether the word takes *lo* or *l'* rather than *il*, and *gli* rather than *i*.
    private static func takesLo(_ word: String) -> Bool {
        let (first, second) = initials(word)
        return vowels.contains(first) || "hzxy".contains(first)
            || (first == "s" && !vowels.contains(second))
            || ["gn", "ps", "pn", "pt", "ct", "ft", "mn"].contains("\(first)\(second)")
    }
}

nonisolated enum HighlightResolver {
    /// Resolves a highlight that is one content word, possibly with auxiliaries, pronouns or an article before it.
    /// Returns nil when the highlight has several content words (a phrase) or the dictionary has nothing for the word.
    static func resolveWord(text: String, readings: [WordReading], in dictionary: WordDictionary) -> ResolvedHighlight? {
        var hasAuxiliary = false, hasVerbPronoun = false, hasArticle = false
        var reflexivePronoun: String?, auxiliary: String?
        var content: [WordReading] = []
        for (index, reading) in readings.enumerated() {
            let next = index + 1 < readings.count ? readings[index + 1].surface : nil
            let word = reading.surface.lowercased()
            if ItalianFunctionWords.auxiliaries.contains(word), readings.count > 1 {
                hasAuxiliary = true
                auxiliary = auxiliary ?? word
            } else if ItalianFunctionWords.reflexivePronouns.contains(word), readings.count > 1 {
                hasVerbPronoun = true
                reflexivePronoun = word
            } else if ItalianFunctionWords.isOtherPronoun(word, before: next), readings.count > 1 {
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
        // Auxiliaries and pronouns go with a verb. Anything else is a phrase, such as *ho fame*.
        if hasAuxiliary || hasVerbPronoun, resolution.entry.kind != .verb { return nil }
        let isReflexive = resolution.entry.kind == .verb && reflexivePronoun.map {
            agrees($0, auxiliary: auxiliary, verb: word.surface, entry: resolution.entry, in: dictionary)
        } == true
        return result(for: resolution, formSeen: text, reflexive: isReflexive, in: dictionary)
    }

    /// The reflexive infinitive of a headword: *lavare* becomes *lavarsi*, *porre* becomes *porsi*.
    static func reflexiveInfinitive(of infinitive: String) -> String {
        if infinitive.hasSuffix("rsi") { return infinitive }
        if infinitive.hasSuffix("rre") { return String(infinitive.dropLast(2)) + "si" }
        if infinitive.hasSuffix("e") { return String(infinitive.dropLast()) + "si" }
        return infinitive + "si"
    }

    /// Whether a pronoun before a verb can be reflexive: it has to be the verb's own person, as in *mi lavo*
    /// but not *mi piace*. The auxiliary gives the person, or else the dictionary's forms of the verb.
    /// When neither does, or the verb is only reflexive, the pronoun counts.
    static func agrees(_ pronoun: String, auxiliary: String?, verb: String, entry: DictionaryEntry,
                       in dictionary: WordDictionary) -> Bool {
        guard !entry.word.hasSuffix("rsi"),
              let pronounPersons = ItalianFunctionWords.reflexivePersons[pronoun] else { return true }
        let verbPersons: Set<Int>
        if let auxiliary {
            verbPersons = ItalianFunctionWords.auxiliaryPersons[auxiliary] ?? []
        } else {
            let written = verb.lowercased()
            verbPersons = Set(dictionary.forms(of: entry).compactMap { form in
                guard form.value.lowercased() == written,
                      form.label.hasPrefix("present-") || form.label.hasPrefix("imperfect-"),
                      let code = form.label.split(separator: "-").last, let number = code.first?.wholeNumberValue
                else { return nil }
                return code.hasSuffix("p") ? number + 3 : number
            })
        }
        return verbPersons.isEmpty || !verbPersons.isDisjoint(with: pronounPersons)
    }

    // MARK: Helpers

    private static func result(for resolution: LemmaResolution, formSeen: String, reflexive: Bool,
                               in dictionary: WordDictionary) -> ResolvedHighlight {
        // A reflexive entry without a definition, chosen by the form or the tools, gives way to the plain verb's.
        let word = resolution.entry.word
        if resolution.entry.kind == .verb, word.hasSuffix("rsi"), dictionary.senses(of: resolution.entry).isEmpty,
           let plain = attachedReflexive(word, in: dictionary)?.entry, !dictionary.senses(of: plain).isEmpty {
            let candidates = ([resolution.entry] + resolution.candidates).filter { $0 != plain }
            return ResolvedHighlight(headword: word,
                                     resolution: LemmaResolution(entry: plain, candidates: candidates, sources: resolution.sources),
                                     formSeen: formSeen, isReflexive: true)
        }
        guard reflexive else {
            return ResolvedHighlight(headword: resolution.entry.word, resolution: resolution, formSeen: formSeen, isReflexive: false)
        }
        let headword = reflexiveInfinitive(of: resolution.entry.word)
        // When the dictionary has the reflexive verb as an entry of its own, that entry is the better source,
        // unless it has no definition and the plain verb has one.
        if let own = dictionary.entries(word: headword).first(where: { $0.kind == .verb }),
           !dictionary.senses(of: own).isEmpty || dictionary.senses(of: resolution.entry).isEmpty {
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
