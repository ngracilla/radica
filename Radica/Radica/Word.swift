import Foundation

/// A word as the app shows it. `id` stays the same when the other fields change.
nonisolated struct Word: Identifiable, Hashable, Sendable {
    let id: String
    /// Whether the dictionary has the word.
    var status: EnrichmentStatus = .found
    let lemma: String
    let partOfSpeech: PartOfSpeech
    /// Every gender the dictionary gives a noun; empty when not known.
    var genders: [Gender] = []
    var ipa: String? = nil
    /// `avere`, `essere` or `avere,essere` for a verb; nil when not known.
    var auxiliary: String? = nil
    /// In Italian; nil when the dictionary has none.
    let definition: String?
    /// The senses after the first, in the dictionary's order.
    let otherSenses: [String]
    /// The word as its file names it, or would; nil for a sample.
    var name: WordName? = nil
    /// The meanings the user chose, from the word's file.
    var meanings: [WordMeaning] = []
    /// The user's sentences without a chosen meaning.
    var examples: [WordExample]
    /// Whether to say that a sentence still needs a meaning.
    var needsDecision = false
    let forms: [WordForm]
    let origin: String?

    init(
        id: String,
        status: EnrichmentStatus = .found,
        lemma: String,
        partOfSpeech: PartOfSpeech,
        genders: [Gender] = [],
        ipa: String? = nil,
        auxiliary: String? = nil,
        definition: String?,
        otherSenses: [String] = [],
        examples: [WordExample] = [],
        forms: [WordForm] = [],
        origin: String? = nil
    ) {
        self.id = id
        self.status = status
        self.lemma = lemma
        self.partOfSpeech = partOfSpeech
        self.genders = genders
        self.ipa = ipa
        self.auxiliary = auxiliary
        self.definition = definition
        self.otherSenses = otherSenses
        self.examples = examples
        self.forms = forms
        self.origin = origin
    }

    /// The noun's gender; nil when not known, and for a noun with both.
    var gender: Gender? { genders.count == 1 ? genders[0] : nil }

    /// The Italian dictionary abbreviation, with the gender for nouns.
    var partOfSpeechLabel: String {
        switch partOfSpeech {
        case .noun:
            switch gender {
            case .masculine: "s.m."
            case .feminine: "s.f."
            case nil: "s."
            }
        case .verb:
            if let auxiliary { "v. (aus. \(auxiliary.replacingOccurrences(of: ",", with: " / ")))" } else { "v." }
        case .adjective: "agg."
        case .adverb: "avv."
        case .phrase: "loc."
        case .other: ""
        }
    }
}

nonisolated extension Word {
    /// The word it comes from, when the user took its meaning from there.
    var root: String? { name?.root }

    /// The dictionary's definitions that the user has not chosen; the root's when the dictionary does not have the word.
    var unchosenDefinitions: [String] {
        let chosen = Set(meanings.map(\.definition))
        return ((definition.map { [$0] } ?? []) + otherSenses).filter { !chosen.contains(MarkdownText.oneLine($0)) }
    }

    /// The same definitions, numbered from 1; a single one has no number.
    var numberedDefinitions: [NumberedDefinition] {
        let definitions = unchosenDefinitions
        return definitions.enumerated().map { NumberedDefinition(number: definitions.count > 1 ? $0.offset + 1 : nil, text: $0.element) }
    }
}

/// A dictionary definition as the word panel lists it.
nonisolated struct NumberedDefinition: Hashable, Sendable {
    let number: Int?
    let text: String
}

/// A meaning the user chose, with their sentences.
nonisolated struct WordMeaning: Hashable, Sendable {
    let definition: String
    var sentences: [WordExample]
}

nonisolated struct WordExample: Hashable, Sendable {
    let sentence: String
    let emphasizedText: String
    /// Where in the sentence, counted in characters, when it is not the first match of the text.
    var emphasizedOffset: Int? = nil
    /// Where the sentence was highlighted; nil for a sample.
    var notePath: String? = nil
    var blockID: String? = nil
    /// The line of the word file it was read from; nil while no meaning is chosen.
    var saved: SavedSentence? = nil

    /// The part of the sentence to emphasize.
    var emphasizedRange: Range<String.Index>? {
        if let emphasizedOffset,
           let start = sentence.index(sentence.startIndex, offsetBy: emphasizedOffset, limitedBy: sentence.endIndex),
           sentence[start...].hasPrefix(emphasizedText) {
            return start..<sentence.index(start, offsetBy: emphasizedText.count)
        }
        return sentence.range(of: emphasizedText)
    }
}

nonisolated struct WordForm: Hashable, Sendable {
    let label: String
    let value: String
}

nonisolated enum PartOfSpeech: Sendable {
    case noun, verb, adjective, adverb
    /// An expression of several words.
    case phrase
    /// Anything else the dictionary lists, such as a pronoun or a preposition.
    case other
}

nonisolated enum Gender: Sendable {
    case masculine, feminine
}

nonisolated extension PartOfSpeech {
    init(_ kind: EntryKind?) {
        self = switch kind {
        case .noun: .noun
        case .verb: .verb
        case .adjective: .adjective
        case .adverb: .adverb
        case .phrase: .phrase
        case .other, nil: .other
        }
    }
}

nonisolated extension Gender {
    /// The genders in a dictionary value such as `masculine,feminine`, the masculine first.
    static func list(_ names: String?) -> [Gender] {
        let names = (names ?? "").split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        return [("masculine", Gender.masculine), ("feminine", .feminine)].filter { names.contains($0.0) }.map(\.1)
    }
}
