import Foundation

/// What became of a highlight.
nonisolated enum HighlightOutcome: Hashable, Sendable {
    /// The dictionary has an entry for the word or phrase.
    case found(ResolvedHighlight)
    /// A phrase the dictionary does not list: it keeps its headword and has no definition.
    case unconfirmed(headword: String, formSeen: String)
    /// Nothing in the dictionary matches.
    case notFound
}

nonisolated enum PhraseResolver {
    /// Resolves a highlight from the language tools' readings of its words.
    ///
    /// Rules, in order: a dictionary phrase as written; one content word with auxiliaries, pronouns or an article;
    /// a verb-led phrase named by the infinitive; anything else as written, unconfirmed.
    static func resolve(text: String, readings: [WordReading], in dictionary: WordDictionary) -> HighlightOutcome {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard readings.count > 1 else {
            return HighlightResolver.resolveWord(text: text, readings: readings, in: dictionary).map(HighlightOutcome.found) ?? .notFound
        }

        if let entry = dictionary.entries(word: text).first {
            return .found(found(entry, headword: entry.word, formSeen: text))
        }
        if let word = HighlightResolver.resolveWord(text: text, readings: readings, in: dictionary) {
            return .found(word)
        }
        if let outcome = verbLed(text: text, readings: readings, in: dictionary) { return outcome }
        return .unconfirmed(headword: text, formSeen: text)
    }

    /// Resolves a highlight with Apple's tools (or a stand-in), reading its words in its sentence.
    static func resolve(_ highlight: Highlight, tools: some LanguageTools, in dictionary: WordDictionary) -> HighlightOutcome {
        let readings: [WordReading]
        if let found = highlight.plainSentenceAndRange {
            readings = tools.readings(in: found.sentence, range: found.range)
        } else {
            readings = tools.readings(in: highlight.text, range: highlight.text.startIndex..<highlight.text.endIndex)
        }
        return resolve(text: highlight.text, readings: readings, in: dictionary)
    }

    // MARK: Verb-led phrases

    private static func verbLed(text: String, readings: [WordReading], in dictionary: WordDictionary) -> HighlightOutcome? {
        var index = 0
        var reflexivePronoun: String?, auxiliary: String?
        // Pronouns and auxiliaries before the verb: *mi rimbocco*, *ho tirato*.
        while index < readings.count - 1 {
            let word = readings[index].surface.lowercased()
            if ItalianFunctionWords.reflexivePronouns.contains(word) {
                reflexivePronoun = word
            } else if ItalianFunctionWords.auxiliaries.contains(word) {
                auxiliary = auxiliary ?? word
            } else if !ItalianFunctionWords.isOtherPronoun(word, before: readings[index + 1].surface) {
                break
            }
            index += 1
        }
        let verbWord = readings[index]
        let skipped = index > 0

        var resolution: LemmaResolution?
        var attachedPronoun = false
        if let attached = HighlightResolver.attachedReflexive(verbWord.surface, in: dictionary) {
            resolution = attached
            attachedPronoun = true
        } else if skipped || verbWord.kind == .verb {
            let reading = WordReading(surface: verbWord.surface, lemma: verbWord.lemma, kind: .verb)
            resolution = LemmaResolver.resolve(reading, in: dictionary)
        }
        guard let resolution, resolution.entry.kind == .verb else { return nil }
        let reflexive = attachedPronoun || reflexivePronoun.map {
            HighlightResolver.agrees($0, auxiliary: auxiliary, verb: verbWord.surface, entry: resolution.entry, in: dictionary)
        } == true

        let rest = readings[(index + 1)...].map(\.surface).joined(separator: " ")
        let plain = resolution.entry.word + " " + rest
        let reflexiveForm = HighlightResolver.reflexiveInfinitive(of: resolution.entry.word) + " " + rest
        // The dictionary decides when it can; otherwise the pronoun decides.
        let names = reflexive ? [reflexiveForm, plain] : [plain, reflexiveForm]
        for name in names {
            if let entry = dictionary.entries(word: name).first {
                return .found(found(entry, headword: entry.word, formSeen: text, reflexive: name == reflexiveForm))
            }
        }
        return .unconfirmed(headword: reflexive ? reflexiveForm : plain, formSeen: text)
    }

    private static func found(_ entry: DictionaryEntry, headword: String, formSeen: String, reflexive: Bool = false) -> ResolvedHighlight {
        ResolvedHighlight(headword: headword,
                          resolution: LemmaResolution(entry: entry, candidates: [], sources: [.wiktionary]),
                          formSeen: formSeen, isReflexive: reflexive)
    }
}
