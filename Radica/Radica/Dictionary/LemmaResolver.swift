import Foundation

/// The dictionary entry chosen for a form, with the other entries the form could also lead to.
nonisolated struct LemmaResolution: Hashable, Sendable {
    let entry: DictionaryEntry
    let candidates: [DictionaryEntry]
    /// Which sources list the written form for the chosen entry.
    let sources: Set<FormSource>
}

nonisolated enum LemmaResolver {
    /// Picks the dictionary entry for a single written form.
    ///
    /// Candidates are the entries the dictionary lists for the form, plus the entry for the tools' proposal.
    /// The choice prefers an entry of the kind the tools read in the sentence, then the proposal, then the first.
    /// Returns nil when nothing in the dictionary matches.
    static func resolve(_ reading: WordReading, in dictionary: WordDictionary) -> LemmaResolution? {
        var listed = dictionary.entries(form: reading.surface)
        let listedSources = Dictionary(listed.map { ($0.entry.id, $0.sources) }, uniquingKeysWith: { $0.union($1) })
        var all = listed.map(\.entry)
        let proposed = reading.lemma.map { dictionary.entries(word: $0) } ?? []
        for entry in proposed where !all.contains(entry) { all.append(entry) }
        listed = []
        guard !all.isEmpty else { return nil }

        let sameKind = reading.kind.map { kind in all.filter { $0.kind == kind } } ?? []
        let pool = sameKind.isEmpty ? all : sameKind
        let proposalKey = reading.lemma.map(WordDictionary.normalized)
        let chosen = pool.first { WordDictionary.normalized($0.word) == proposalKey } ?? pool[0]
        return LemmaResolution(entry: chosen, candidates: all.filter { $0 != chosen },
                               sources: listedSources[chosen.id] ?? [])
    }
}
