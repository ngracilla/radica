import Foundation

/// The kind of block a highlight sits in, kept so a later change can decide where a block id may go.
nonisolated enum BlockKind: String, Hashable, Sendable {
    case paragraph
    case listItem
    case quote
    case heading
    case tableRow
}

/// A word or expression highlighted with `==` in a note.
nonisolated struct Highlight: Hashable, Sendable {
    /// The highlighted words, without the markers.
    let text: String
    /// The sentence that holds the highlight, as readable text. Highlights in it stay marked as `==text==`;
    /// use `plainSentence` for the sentence without the marks.
    let sentence: String
    /// The whole block that holds the highlight, as readable text.
    let paragraph: String
    let blockKind: BlockKind
    /// The block id at the end of the highlight's block, such as `k3x9fa` for `^k3x9fa`, if it has one.
    let blockID: String?
    /// Which time this text is highlighted in its block: 1 for the first, 2 for the second.
    let occurrence: Int
    /// Which time this text is highlighted in its sentence: 1 for the first, 2 for the second.
    var occurrenceInSentence = 1

    /// Who this highlight is, once its note has a `radica_source_id` and its block has an id.
    func identity(noteID: String?) -> HighlightIdentity? {
        guard let noteID, let blockID else { return nil }
        return HighlightIdentity(noteID: noteID, blockID: blockID, text: text, occurrence: occurrence)
    }

    var plainSentence: String { sentence.replacingOccurrences(of: "==", with: "") }
}

/// A highlight's identity: it stays the same when the note is edited elsewhere or renamed,
/// as long as the paragraph keeps its block id and the highlighted text is unchanged.
nonisolated struct HighlightIdentity: Hashable, Sendable {
    let noteID: String
    let blockID: String
    let text: String
    let occurrence: Int
}
