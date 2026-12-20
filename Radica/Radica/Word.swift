/// A word as the app shows it. `id` stays the same when the other fields change.
nonisolated struct Word: Identifiable, Hashable, Sendable {
    let id: String
    let lemma: String
    let partOfSpeech: PartOfSpeech
    var gender: Gender? = nil
    var ipa: String? = nil
    /// In Italian.
    let definition: String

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

nonisolated enum PartOfSpeech: Sendable {
    case noun, verb, adjective, adverb
}

nonisolated enum Gender: Sendable {
    case masculine, feminine
}
