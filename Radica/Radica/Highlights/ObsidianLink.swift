import Foundation

/// The address that opens a note in Obsidian.
nonisolated enum ObsidianLink {
    private static let allowed = CharacterSet(
        charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_.~")

    /// `vault` is the vault's name and `notePath` the note's path inside it, such as `sources/Page.md`; the address carries only the note's name.
    /// With a `blockID`, Obsidian opens the note at that block.
    static func url(vault: String, notePath: String, blockID: String? = nil) -> URL? {
        // Only the note's name: a path is read relative to the note open in Obsidian,
        // which gave `sources/sources/...`. Obsidian finds a note by name wherever it is.
        let name = notePath.split(separator: "/").last.map(String.init) ?? notePath
        let file = name.hasSuffix(".md") ? String(name.dropLast(3)) : name
        // The file system returns accented letters decomposed (a + accent mark). Obsidian looks
        // notes up with composed letters, and when it finds nothing it creates a new note.
        func encoded(_ text: String) -> String {
            let composed = text.precomposedStringWithCanonicalMapping
            return composed.addingPercentEncoding(withAllowedCharacters: allowed) ?? composed
        }
        let block = blockID.map { "%23%5E\(encoded($0))" } ?? ""
        return URL(string: "obsidian://open?vault=\(encoded(vault))&file=\(encoded(file))\(block)")
    }
}
