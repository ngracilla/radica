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

    var plainSentence: String { sentence.replacingOccurrences(of: "==", with: "") }
}
