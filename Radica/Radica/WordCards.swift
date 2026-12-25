import Foundation

/// Builds the cards from the highlights in the sources.
nonisolated enum WordCards {
    /// One word for each dictionary word highlighted, from the most recently changed sources first.
    /// A highlight without a result in `enrichments` is left out.
    static func build(_ sources: [Source], enrichments: [Highlight: Enrichment]) -> [Word] {
        let newestFirst = sources.sorted { first, second in
            let (a, b) = (first.modified ?? .distantPast, second.modified ?? .distantPast)
            if a != b { return a > b }
            return first.note.path.localizedStandardCompare(second.note.path) == .orderedAscending
        }

        var order: [String] = []
        var data: [String: Enrichment] = [:]
        var examples: [String: [WordExample]] = [:]
        for source in newestFirst {
            for highlight in source.highlights {
                guard let enrichment = enrichments[highlight] else { continue }
                let id = id(of: enrichment)
                if data[id] == nil {
                    order.append(id)
                    data[id] = enrichment
                }
                var example = enrichment.example
                example.notePath = source.note.path
                example.blockID = highlight.blockID
                // Only a sentence from the same note and block is a repeat, so every source stays reachable.
                let repeats = examples[id]?.contains {
                    $0.sentence == example.sentence && $0.emphasizedText == example.emphasizedText
                        && $0.notePath == example.notePath && $0.blockID == example.blockID
                } ?? false
                if !repeats { examples[id, default: []].append(example) }
            }
        }
        return order.compactMap { id in data[id]?.word(id: id, examples: examples[id] ?? []) }
    }

    /// The same dictionary word and part of speech; without a dictionary entry, the same text.
    static func id(of enrichment: Enrichment) -> String {
        let group = enrichment.status == .found ? enrichment.kind?.rawValue ?? "other" : "unlisted"
        return "\(group):\(WordDictionary.normalized(enrichment.lemma))"
    }
}
