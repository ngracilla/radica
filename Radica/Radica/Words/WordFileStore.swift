import Foundation

/// A meaning chosen for one of the user's sentences.
nonisolated struct WordChoice: Sendable {
    let sentence: SavedSentence
    let definition: String
    /// The word to save it under.
    let name: WordName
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
        for note in notes {
            guard let text = try? access.read(note.url) else {
                unreadable.append(note.url.deletingPathExtension().lastPathComponent)
                continue
            }
            guard let layout = WordFileLayout(text) else { continue }
            let targets = Set(layout.meanings.flatMap(\.sentences).map(\.target)).filter {
                FileManager.default.fileExists(atPath: vault.appending(path: $0 + ".md").path)
            }
            if let file = WordFile(note: note, text: text, modified: SourceProcessor.modificationDate(of: note.url),
                                   existingTargets: targets) { files.append(file) }
        }
        return (files, unreadable)
    }

    /// Saves a choice in the word's file, which is made if there is none, and then removes the sentence from where it was.
    static func save(_ choice: WordChoice, in vault: URL, access: Access = Access()) throws(WordFileError) {
        let (files, unreadable) = read(notes(in: vault), in: vault, access: access)
        if let name = unreadable.first { throw .unreadable(name) }

        let saved: URL
        if let file = files.first(where: { $0.name.key == choice.name.key }) {
            saved = file.note.url
            try update(saved, access: access) { layout in
                let current = layout.meanings.first { $0.sentences.contains { $0.item == choice.sentence.item } }
                guard current?.definition != MarkdownText.oneLine(choice.definition) else { return }
                if choice.from == choice.name.key { layout.remove(choice.sentence, dictionary: choice.fromDefinitions) }
                layout.add(choice.sentence, to: choice.definition)
            }
        } else {
            saved = try create(choice, in: vault, access: access)
        }

        for file in files where file.name.key == choice.from && file.note.url != saved
            && file.meanings.contains(where: { $0.sentences.contains { $0.item == choice.sentence.item } }) {
            do {
                try update(file.note.url, access: access) { $0.remove(choice.sentence, dictionary: choice.fromDefinitions) }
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
