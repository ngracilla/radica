import Foundation

/// A highlight in one source. Two sources can hold the same highlight.
nonisolated struct HighlightPlace: Hashable, Sendable {
    let notePath: String
    let highlight: Highlight
}

/// Finds the saved sentence of each highlight.
nonisolated enum WordMatching {
    /// Where a highlight was saved: the word, and the definition it is under.
    struct Match: Hashable, Sendable {
        let key: String
        let definition: String
        let sentence: SavedSentence
    }

    /// A saved sentence matches a highlight in its source with the same sentence and marked text, in its block when that
    /// block is still there. When the sentence was edited, it matches the only highlight of the same text in its block.
    static func matches(_ files: [WordFile], in sources: [Source]) -> [HighlightPlace: [Match]] {
        var result: [HighlightPlace: [Match]] = [:]
        let lines = sources.map { source in
            source.highlights.compactMap { highlight in
                SavedSentence(example(of: highlight, in: source)).map { (highlight: highlight, line: $0) }
            }
        }
        for file in files {
            for meaning in file.meanings {
                for saved in meaning.sentences {
                    for (source, highlights) in zip(sources, lines) where saved.links(to: source.note.path) {
                        let hasBlock = saved.blockID.map(source.blockIDs.contains) == true
                            || highlights.contains { $0.highlight.blockID == saved.blockID }
                        var found = highlights.filter {
                            $0.line.hasSameText(as: saved)
                                && (saved.blockID == nil || !hasBlock || $0.highlight.blockID == saved.blockID)
                        }
                        if found.isEmpty, saved.blockID != nil {
                            let sameWord = highlights.filter { $0.highlight.blockID == saved.blockID && $0.line.marked == saved.marked }
                            if sameWord.count == 1 { found = sameWord }
                        }
                        for highlight in found.map(\.highlight) {
                            result[HighlightPlace(notePath: source.note.path, highlight: highlight), default: []]
                                .append(Match(key: file.name.key, definition: meaning.definition, sentence: saved))
                        }
                    }
                }
            }
        }
        return result
    }

    static func example(of highlight: Highlight, in source: Source) -> WordExample {
        var example = WordExample(highlight)
        example.notePath = source.note.path
        example.blockID = highlight.blockID
        return example
    }
}

nonisolated extension WordExample {
    /// The highlight's own sentence, with the highlighted text emphasized.
    init(_ highlight: Highlight) {
        self.init(sentence: highlight.plainSentence, emphasizedText: highlight.text)
        if let marked = highlight.plainSentenceAndRange,
           marked.range.lowerBound != marked.sentence.range(of: highlight.text)?.lowerBound {
            emphasizedOffset = marked.sentence.distance(from: marked.sentence.startIndex, to: marked.range.lowerBound)
        }
    }

    /// A sentence read from a word file.
    init(_ saved: SavedSentence, notePath: String?, blockID: String?) {
        self.init(sentence: saved.sentence, emphasizedText: saved.marked, emphasizedOffset: saved.before.count,
                  notePath: notePath, blockID: blockID, saved: saved)
    }
}
