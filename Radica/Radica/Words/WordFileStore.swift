import Foundation

/// A meaning chosen for one of the user's sentences.
nonisolated struct WordChoice: Sendable {
    let sentence: SavedSentence
    let definition: String
    /// The word to save it under.
    let name: WordName
    /// The word the definition was taken from, to record in the file; nil leaves the file's own.
    var root: String? = nil
    /// The key of the word the sentence is saved under now; nil when it has no meaning yet.
    var from: String? = nil
    /// The dictionary's definitions of that word. Only these are removed when they are left without sentences.
    var fromDefinitions: [String] = []
}

nonisolated enum WordFileError: Error, Equatable {
    /// A word file could not be read, so it is not known which words have a file.
    case unreadable(String)
    case notSaved
    /// The sentence is in the new word's file, and still in the old one's.
    case notRemovedFromOldWord
}

/// Reads and writes the vault's `words` folder.
nonisolated enum WordFileStore {
    static let folderName = "words"
    private static let attempts = 3
    private static let saving = NSLock()

    /// The file operations, so tests can make them fail or change a file in between.
    struct Access: Sendable {
        var read: @Sendable (URL) throws -> String = { try VaultFiles.read($0) }
        var replace: @Sendable (String, URL, String) throws -> Bool = { try VaultFiles.replace($0, at: $1, ifStill: $2) }
        var create: @Sendable (String, URL) throws -> Void = { try VaultFiles.create($0, at: $1) }
    }

    /// The notes in `words`. A vault without the folder has none.
    static func notes(in vault: URL) -> [VaultNote] {
        VaultFiles.notes(in: vault.appending(path: folderName, directoryHint: .isDirectory)).map {
            VaultNote(url: $0.url, path: "\(folderName)/\($0.path)")
        }
    }

    /// Radica's files among `notes`, and the names of those that could not be read.
    static func read(_ notes: [VaultNote], in vault: URL, access: Access = Access()) -> (files: [WordFile], unreadable: [String]) {
        var files: [WordFile] = [], unreadable: [String] = []
        // Only needed for links that Obsidian shortened to a name.
        lazy var allPaths = VaultFiles.notes(in: vault).map(\.path)
        for note in notes {
            guard let text = try? access.read(note.url) else {
                unreadable.append(note.url.deletingPathExtension().lastPathComponent)
                continue
            }
            guard let layout = WordFileLayout(text) else { continue }
            var paths: [String: String] = [:]
            for sentence in layout.meanings.flatMap(\.sentences) where paths[sentence.target] == nil {
                if FileManager.default.fileExists(atPath: vault.appending(path: sentence.target + ".md").path) {
                    paths[sentence.target] = sentence.target + ".md"
                } else if !sentence.target.contains("/") {
                    paths[sentence.target] = allPaths.first(where: sentence.links)
                }
            }
            if let file = WordFile(note: note, text: text, modified: SourceProcessor.modificationDate(of: note.url),
                                   linkedPaths: paths) { files.append(file) }
        }
        return (files, unreadable)
    }

    /// Saves a choice in the word's file, which is made if there is none, and then removes the sentence from where it was.
    /// Saves run one at a time: two at once could each find no file for a word, and make two.
    static func save(_ choice: WordChoice, in vault: URL, access: Access = Access()) throws(WordFileError) {
        saving.lock()
        defer { saving.unlock() }
        let (files, unreadable) = read(notes(in: vault), in: vault, access: access)
        if let name = unreadable.first { throw .unreadable(name) }

        // Where the sentence is now. One that had no meaning on screen may have been given one since.
        func isCurrent(_ sentence: SavedSentence) -> Bool {
            choice.from == nil ? sentence.isSameSentence(as: choice.sentence) : sentence.item == choice.sentence.item
        }

        let saved: URL
        if let file = files.first(where: { $0.name.key == choice.name.key }) {
            saved = file.note.url
            try update(saved, access: access) { layout in
                if let root = choice.root { layout.setRoot(root) }
                let current = layout.meanings.first { $0.sentences.contains(where: isCurrent) }
                guard current?.definition != MarkdownText.oneLine(choice.definition) else { return }
                if choice.from == nil || choice.from == choice.name.key {
                    for sentence in layout.meanings.flatMap(\.sentences).filter(isCurrent) {
                        layout.remove(sentence, dictionary: choice.fromDefinitions)
                    }
                }
                layout.add(choice.sentence, to: choice.definition)
            }
        } else {
            saved = try create(choice, in: vault, access: access)
        }

        for file in files where (choice.from == nil || file.name.key == choice.from) && file.note.url != saved {
            let old = file.meanings.flatMap(\.sentences).filter(isCurrent)
            guard !old.isEmpty else { continue }
            do {
                try update(file.note.url, access: access) { layout in
                    for sentence in old { layout.remove(sentence, dictionary: choice.fromDefinitions) }
                }
            } catch {
                throw .notRemovedFromOldWord
            }
        }
    }

    /// Applies an edit to the file as it is now. When the file changes before it is written, the edit is applied again.
    private static func update(_ url: URL, access: Access, _ edit: (inout WordFileLayout) -> Void) throws(WordFileError) {
        for _ in 0..<attempts {
            guard let text = try? access.read(url), var layout = WordFileLayout(text) else { throw .notSaved }
            edit(&layout)
            if layout.text == text { return }
            guard let isWritten = try? access.replace(layout.text, url, text) else { throw .notSaved }
            if isWritten { return }
        }
        throw .notSaved
    }

    private static func create(_ choice: WordChoice, in vault: URL, access: Access) throws(WordFileError) -> URL {
        guard var layout = WordFileLayout(WordFileLayout.newFile(choice.name)) else { throw .notSaved }
        if let root = choice.root { layout.setRoot(root) }
        layout.add(choice.sentence, to: choice.definition)
        let folder = vault.appending(path: folderName, directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for _ in 0..<attempts {
            let taken = Set((try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? [])
            let url = folder.appending(path: fileName(for: choice.name, taken: taken))
            do {
                try access.create(layout.text, url)
                return url
            } catch CocoaError.fileWriteFileExists {
                continue
            } catch {
                throw .notSaved
            }
        }
        throw .notSaved
    }

    /// `potere.md`, or when that is taken `potere (s.).md`, then `potere (s.) 2.md`.
    static func fileName(for name: WordName, taken: Set<String>) -> String {
        func key(_ text: String) -> String { text.precomposedStringWithCanonicalMapping.lowercased() }
        let taken = Set(taken.map(key))
        // Characters that a file name or an Obsidian link cannot have.
        let allowed = String(name.lemma.precomposedStringWithCanonicalMapping.map { "/\\:*?\"<>|#^[]".contains($0) ? " " : $0 })
        var base = MarkdownText.oneLine(allowed)
        while base.hasPrefix(".") { base.removeFirst() }
        if base.isEmpty { base = "parola" }
        if !taken.contains(key(base + ".md")) { return base + ".md" }
        if let abbreviation = name.kind.flatMap(abbreviation) { base += " (\(abbreviation))" }
        if !taken.contains(key(base + ".md")) { return base + ".md" }
        var number = 2
        while taken.contains(key("\(base) \(number).md")) { number += 1 }
        return "\(base) \(number).md"
    }

    private static func abbreviation(_ kind: EntryKind) -> String? {
        switch kind {
        case .noun: "s."
        case .verb: "v."
        case .adjective: "agg."
        case .adverb: "avv."
        case .phrase: "loc."
        case .other: nil
        }
    }
}
