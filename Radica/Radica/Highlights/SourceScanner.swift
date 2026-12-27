import Foundation

/// A note in the `sources` folder with the highlights found in it.
nonisolated struct Source: Identifiable, Hashable, Sendable {
    enum State: Hashable, Sendable {
        case ready
        /// The note is in iCloud but not on this device yet.
        case downloading
        case unreadable(String)
    }

    /// The note; its path is relative to the vault, such as `sources/Page.md`.
    let note: VaultNote
    var highlights: [Highlight]
    var state: State
    /// The note's `radica_source_id`, if it has one.
    var sourceID: String? = nil
    /// When Radica processed the note, from `radica_processed`.
    var processedAt: Date? = nil
    /// When the note's file was last changed.
    var modified: Date? = nil
    /// True when processing would write to the note.
    var needsProcessing = false
    /// Every block id in the note, also of paragraphs without a highlight.
    var blockIDs: Set<String> = []

    var id: URL { note.url }
    var isProcessed: Bool { sourceID != nil }
}

/// Reads the `sources` folder. It never writes; `SourceProcessor` does.
nonisolated enum SourceScanner {
    static let folderName = "sources"

    /// The notes in `sources`, or nil when the vault has no such folder.
    static func notes(in vault: URL) -> [VaultNote]? {
        let folder = vault.appending(path: folderName, directoryHint: .isDirectory)
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: folder.path, isDirectory: &isDirectory), isDirectory.boolValue else {
            return nil
        }
        return VaultFiles.notes(in: folder).map {
            VaultNote(url: $0.url, path: "\(folderName)/\($0.path)")
        }
    }

    static func read(_ notes: [VaultNote]) -> [Source] {
        notes.map { note in
            do {
                let text = try VaultFiles.read(note.url)
                let analysis = HighlightParser.analyze(text)
                return Source(
                    note: note, highlights: analysis.highlights, state: .ready,
                    sourceID: SourceProcessing.sourceID(in: text),
                    processedAt: SourceProcessing.date(from: SourceProcessing.property("radica_processed", in: text)),
                    modified: SourceProcessor.modificationDate(of: note.url),
                    needsProcessing: SourceProcessing.needsProcessing(analysis, in: text),
                    blockIDs: SourceProcessing.blockIDs(in: text))
            } catch {
                return Source(note: note, highlights: [], state: .unreadable(error.localizedDescription))
            }
        }
    }
}
