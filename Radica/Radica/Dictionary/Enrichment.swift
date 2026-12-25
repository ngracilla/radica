import Foundation

/// Where a field of the word data came from.
nonisolated enum FieldSource: String, Hashable, Sendable {
    case italianWiktionary = "Italian Wiktionary"
    case morphIt = "Morph-it!"
    case appleLanguageTools = "Apple's language tools"
    case appRule = "A rule of the app"
    case userSource = "Your source"
}

nonisolated enum EnrichmentField: Hashable, Sendable {
    case lemma, definition, forms, origin, example
}

nonisolated enum EnrichmentStatus: Hashable, Sendable {
    case found
    /// A phrase the dictionary does not list: it keeps its headword and has no definition.
    case unconfirmed
    case notFound
}

/// The word data for one highlight, as plain values. The app builds the `Word` for its screens from this.
nonisolated struct Enrichment: Hashable, Sendable {
    let status: EnrichmentStatus
    /// The dictionary form, or the phrase's headword; for a highlight not found, the text as written.
    let lemma: String
    let kind: EntryKind?
    /// `masculine`, `feminine` or `masculine,feminine`.
    let gender: String?
    /// `avere`, `essere` or `avere,essere` for a verb.
    let auxiliary: String?
    let definition: String?
    let otherSenses: [String]
    let forms: [WordForm]
    let origin: String?
    /// Other entries the written form could also lead to.
    let candidates: [DictionaryEntry]
    /// The highlight as written, such as *ho mangiato*.
    let formSeen: String
    /// The highlight's own sentence with the highlighted text emphasized.
    let example: WordExample
    let sources: [EnrichmentField: FieldSource]

    var hasDefinition: Bool { definition != nil }
}

nonisolated enum Enricher {
    /// Works out the word data for a highlight.
    static func enrich(_ highlight: Highlight, tools: some LanguageTools, in dictionary: WordDictionary) -> Enrichment {
        make(highlight, outcome: PhraseResolver.resolve(highlight, tools: tools, in: dictionary), in: dictionary)
    }

    static func make(_ highlight: Highlight, outcome: HighlightOutcome, in dictionary: WordDictionary) -> Enrichment {
        var example = WordExample(sentence: highlight.plainSentence, emphasizedText: highlight.text)
        if let marked = highlight.plainSentenceAndRange, marked.range.lowerBound != marked.sentence.range(of: highlight.text)?.lowerBound {
            example.emphasizedOffset = marked.sentence.distance(from: marked.sentence.startIndex, to: marked.range.lowerBound)
        }
        switch outcome {
        case .notFound:
            return Enrichment(status: .notFound, lemma: highlight.text, kind: nil, gender: nil, auxiliary: nil, definition: nil,
                              otherSenses: [], forms: [], origin: nil, candidates: [], formSeen: highlight.text,
                              example: example, sources: [.example: .userSource])
        case .unconfirmed(let headword, let formSeen):
            return Enrichment(status: .unconfirmed, lemma: headword, kind: .phrase, gender: nil, auxiliary: nil, definition: nil,
                              otherSenses: [], forms: [], origin: nil, candidates: [], formSeen: formSeen,
                              example: example, sources: [.lemma: .appRule, .example: .userSource])
        case .found(let resolved):
            let entry = resolved.resolution.entry
            let senses = dictionary.senses(of: entry)
            let forms = ItalianFormLabels.labelled(dictionary.forms(of: entry), kind: entry.kind)
            let origin = entry.etymology.flatMap { $0.isEmpty ? nil : $0 }
            var sources: [EnrichmentField: FieldSource] = [.lemma: lemmaSource(resolved), .example: .userSource]
            if !senses.isEmpty { sources[.definition] = .italianWiktionary }
            if !forms.isEmpty { sources[.forms] = .italianWiktionary }
            if origin != nil { sources[.origin] = .italianWiktionary }
            // Reflexive verbs take *essere*, whatever the entry of the plain verb says.
            let isReflexiveVerb = entry.kind == .verb && (resolved.isReflexive || resolved.headword.hasSuffix("rsi"))
            return Enrichment(status: .found, lemma: resolved.headword, kind: entry.kind, gender: entry.gender,
                              auxiliary: isReflexiveVerb ? "essere" : entry.auxiliary, definition: senses.first, otherSenses: Array(senses.dropFirst()),
                              forms: forms, origin: origin, candidates: resolved.resolution.candidates,
                              formSeen: resolved.formSeen, example: example, sources: sources)
        }
    }

    private static func lemmaSource(_ resolved: ResolvedHighlight) -> FieldSource {
        let seen = WordDictionary.normalized(resolved.formSeen)
        let namedByRule = resolved.isReflexive
            || (seen.contains(" ") && WordDictionary.normalized(resolved.headword) != seen)
        if namedByRule { return .appRule }
        let sources = resolved.resolution.sources
        if sources.contains(.wiktionary) { return .italianWiktionary }
        if sources.contains(.morphit) { return .morphIt }
        return .appleLanguageTools
    }
}

/// The Italian names of the forms the dictionary file keeps, and the order they are shown in.
nonisolated enum ItalianFormLabels {
    private static let people = ["1s": "io", "2s": "tu", "3s": "lui/lei", "1p": "noi", "2p": "voi", "3p": "loro"]

    private static let verbOrder: [(key: String, label: String)] = {
        var order = [("gerund", "gerundio"), ("participle-present", "participio presente"), ("participle-past", "participio passato")]
        for (tense, name) in [("present", "presente"), ("imperfect", "imperfetto")] {
            for person in ["1s", "2s", "3s", "1p", "2p", "3p"] {
                order.append(("\(tense)-\(person)", "\(name) (\(people[person]!))"))
            }
        }
        return order
    }()

    private static let nounOrder: [(key: String, label: String)] = [
        ("m-sg", "maschile singolare"), ("f-sg", "femminile singolare"),
        ("m-pl", "maschile plurale"), ("f-pl", "femminile plurale"), ("pl", "plurale"),
    ]

    /// The forms with a known label, in the order of the table; others are left out.
    static func labelled(_ forms: [DictionaryForm], kind: EntryKind) -> [WordForm] {
        let order: [(key: String, label: String)]
        switch kind {
        case .verb: order = verbOrder
        case .noun, .adjective: order = nounOrder
        default: return []
        }
        var result: [WordForm] = []
        for (key, label) in order {
            for value in Set(forms.filter { $0.label == key }.map(\.value)).sorted() where !result.contains(where: { $0.label == label && $0.value == value }) {
                result.append(WordForm(label: label, value: value))
            }
        }
        return result
    }
}

nonisolated extension Enrichment {
    /// The word as the card and panel show it, with its own sentence.
    var word: Word {
        word(id: WordDictionary.normalized(lemma), examples: [example])
    }

    func word(id: String, examples: [WordExample]) -> Word {
        let partOfSpeech: PartOfSpeech = switch kind {
        case .noun: .noun
        case .verb: .verb
        case .adjective: .adjective
        case .adverb: .adverb
        case .phrase: .phrase
        case .other, nil: .other
        }
        let gender: Gender? = switch self.gender {
        case "masculine": .masculine
        case "feminine": .feminine
        default: nil
        }
        return Word(id: id, status: status, lemma: lemma, partOfSpeech: partOfSpeech, gender: gender, auxiliary: auxiliary,
                    definition: definition, otherSenses: otherSenses, examples: examples, forms: forms, origin: origin)
    }
}
