import Foundation

/// A Markdown note in the vault.
nonisolated struct VaultNote: Identifiable, Hashable, Sendable {
    let url: URL
    /// The path inside the vault, shown in lists.
    let path: String

    var id: URL { url }
}

nonisolated enum VaultSaveResult: Equatable, Sendable {
    case saved
    /// The note had changed since it was loaded, so the app's text went to this new note beside it.
    case keptBoth(copy: URL)
}

/// Reads and writes notes with file coordination, so the app cooperates with iCloud and Obsidian.
nonisolated enum VaultFiles {
    /// Every `.md` file in the vault, including subfolders, without hidden files and folders.
    static func notes(in vault: URL) -> [VaultNote] {
        let root = vault.resolvingSymlinksInPath()
        guard let files = FileManager.default.enumerator(
            at: root,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) else { return [] }
        return files
            .compactMap { $0 as? URL }
            .filter { $0.pathExtension.lowercased() == "md" }
            .map { VaultNote(url: $0, path: relativePath(of: $0, in: root)) }
            .sorted { $0.path.localizedStandardCompare($1.path) == .orderedAscending }
    }

    /// The path of a file inside a folder. iOS gives the same folder with and without `/private` in front,
    /// as in `/private/var/mobile` and `/var/mobile`, so that part is left out of both before comparing.
    static func relativePath(of file: URL, in folder: URL) -> String {
        func components(_ url: URL) -> ArraySlice<String> {
            let all = url.pathComponents
            return all.dropFirst(all.dropFirst().first == "private" ? 2 : 1)
        }
        return components(file).dropFirst(components(folder).count).joined(separator: "/")
    }

    static func read(_ url: URL) throws -> String {
        var coordinationError: NSError?
        var result: Result<String, Error>?
        NSFileCoordinator().coordinate(readingItemAt: url, error: &coordinationError) { url in
            result = Result { try String(contentsOf: url, encoding: .utf8) }
        }
        if let coordinationError { throw coordinationError }
        guard let result else { throw CocoaError(.fileReadUnknown) }
        return try result.get()
    }

    /// Creates a new note. It never replaces an existing file.
    static func create(_ text: String, at url: URL) throws {
        var coordinationError: NSError?
        var result: Result<Void, Error>?
        NSFileCoordinator().coordinate(writingItemAt: url, error: &coordinationError) { url in
            result = Result { try Data(text.utf8).write(to: url, options: .withoutOverwriting) }
        }
        if let coordinationError { throw coordinationError }
        guard let result else { throw CocoaError(.fileWriteUnknown) }
        try result.get()
    }

    /// Saves `text` only if the note still holds `loaded`, read again at the moment of saving.
    /// Otherwise the note stays as it is and `text` is saved as a new note beside it.
    static func save(_ text: String, to url: URL, loaded: String) throws -> VaultSaveResult {
        var coordinationError: NSError?
        var result: Result<VaultSaveResult, Error>?
        NSFileCoordinator().coordinate(writingItemAt: url, options: .forMerging, error: &coordinationError) { url in
            result = Result {
                if try String(contentsOf: url, encoding: .utf8) == loaded {
                    try text.write(to: url, atomically: true, encoding: .utf8)
                    return .saved
                }
                let copy = copyURL(beside: url, label: "Radica copy")
                try Data(text.utf8).write(to: copy, options: .withoutOverwriting)
                return .keptBoth(copy: copy)
            }
        }
        if let coordinationError { throw coordinationError }
        guard let result else { throw CocoaError(.fileWriteUnknown) }
        return try result.get()
    }

    /// Replaces the note's text only if it still holds `loaded`, read again at the moment of saving.
    /// Unlike `save`, it never makes a copy: when the note has changed it returns false and writes nothing.
    static func replace(_ text: String, at url: URL, ifStill loaded: String) throws -> Bool {
        var coordinationError: NSError?
        var result: Result<Bool, Error>?
        NSFileCoordinator().coordinate(writingItemAt: url, options: .forMerging, error: &coordinationError) { url in
            result = Result {
                guard try String(contentsOf: url, encoding: .utf8) == loaded else { return false }
                try text.write(to: url, atomically: true, encoding: .utf8)
                return true
            }
        }
        if let coordinationError { throw coordinationError }
        guard let result else { throw CocoaError(.fileWriteUnknown) }
        return try result.get()
    }

    /// A name for a new note beside `url`, such as `Note (Radica copy 20261220-120000-123).md`.
    static func copyURL(beside url: URL, label: String) -> URL {
        let name = url.deletingPathExtension().lastPathComponent
        // The random part keeps names apart when several copies are made in the same millisecond.
        let unique = UUID().uuidString.prefix(4).lowercased()
        return url.deletingLastPathComponent().appending(path: "\(name) (\(label) \(stamp())-\(unique)).md")
    }

    /// Sets one frontmatter property and leaves the rest alone. A note without frontmatter gains a block.
    /// Notes with Windows line endings (CRLF) keep them.
    static func settingProperty(_ key: String, to value: String, in text: String) -> String {
        let crlf = text.contains("\r\n")
        let ending = crlf ? "\r" : ""
        var lines = text.components(separatedBy: "\n")
        let line = "\(key): \(value)\(ending)"
        // Frontmatter opens with `---` and closes with `---` or `...`, as YAML allows; the closing line is kept.
        func trimmed(_ line: String) -> String { line.trimmingCharacters(in: .whitespacesAndNewlines) }
        guard let first = lines.first, trimmed(first) == "---",
              let end = lines.dropFirst().firstIndex(where: { trimmed($0) == "---" || trimmed($0) == "..." }) else {
            let newline = crlf ? "\r\n" : "\n"
            return "---\(newline)\(key): \(value)\(newline)---\(newline)" + text
        }
        if let existing = lines[1..<end].firstIndex(where: { $0.hasPrefix("\(key):") }) {
            lines[existing] = line
        } else {
            lines.insert(line, at: end)
        }
        return lines.joined(separator: "\n")
    }

    static func stamp() -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd-HHmmss-SSS"
        return formatter.string(from: Date())
    }
}
