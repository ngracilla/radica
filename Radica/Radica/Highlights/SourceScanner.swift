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

    var id: URL { note.url }
}

/// Reads the `sources` folder. It never writes.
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
                return Source(note: note, highlights: HighlightParser.highlights(in: text), state: .ready)
            } catch {
                return Source(note: note, highlights: [], state: .unreadable(error.localizedDescription))
            }
        }
    }
}
