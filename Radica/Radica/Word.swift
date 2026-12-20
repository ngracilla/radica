/// A word as the app shows it. `id` stays the same when the other fields change.
nonisolated struct Word: Identifiable, Hashable, Sendable {
    let id: String
    let lemma: String
    let partOfSpeech: PartOfSpeech
    var gender: Gender? = nil
    var ipa: String? = nil
    /// In Italian.
    let definition: String
    let examples: [WordExample]
    let forms: [WordForm]
    let synonyms: [String]
    let origin: String?

    init(
        id: String,
        lemma: String,
        partOfSpeech: PartOfSpeech,
        gender: Gender? = nil,
        ipa: String? = nil,
        definition: String,
        examples: [WordExample] = [],
        forms: [WordForm] = [],
        synonyms: [String] = [],
        origin: String? = nil
    ) {
        self.id = id
        self.lemma = lemma
        self.partOfSpeech = partOfSpeech
        self.gender = gender
        self.ipa = ipa
        self.definition = definition
        self.examples = examples
        self.forms = forms
        self.synonyms = synonyms
        self.origin = origin
    }

    /// The Italian dictionary abbreviation, with the gender for nouns.
    var partOfSpeechLabel: String {
        switch partOfSpeech {
        case .noun:
            switch gender {
            case .masculine: "s.m."
            case .feminine: "s.f."
            case nil: "s."
            }
        case .verb: "v."
        case .adjective: "agg."
        case .adverb: "avv."
        }
    }
}

nonisolated struct WordExample: Hashable, Sendable {
    let sentence: String
    let emphasizedText: String
}

nonisolated struct WordForm: Hashable, Sendable {
    let label: String
    let value: String
}

nonisolated enum PartOfSpeech: Sendable {
    case noun, verb, adjective, adverb
}

nonisolated enum Gender: Sendable {
    case masculine, feminine
}
