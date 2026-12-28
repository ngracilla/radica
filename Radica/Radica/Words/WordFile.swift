import Foundation

/// A word as a file names it: the dictionary form with its part of speech.
nonisolated struct WordName: Hashable, Sendable {
    let lemma: String
    /// Nil when the part of speech is not known, as for a word the dictionary does not have.
    let kind: EntryKind?
    /// `masculine`, `feminine` or `masculine,feminine`.
    var gender: String? = nil
    /// `avere`, `essere` or `avere,essere` for a verb.
    var auxiliary: String? = nil
    /// The word it comes from, such as `corpo` for `corpicino`, when the user took its meaning from there.
    var root: String? = nil

    /// The same for every highlight, file and card of one word.
    var key: String { Self.key(lemma: lemma, kind: kind) }

    static func key(lemma: String, kind: EntryKind?) -> String {
        "\(kind?.rawValue ?? "unlisted"):\(WordDictionary.normalized(lemma.precomposedStringWithCanonicalMapping))"
    }
}

/// One of the user's sentences as a line of a word file: `- "Devo **aggiornare** il telefono." [[sources/Prova#^e2|Prova]]`.
nonisolated struct SavedSentence: Hashable, Sendable {
    let before: String
    /// The highlighted text, in bold in the file.
    let marked: String
    let after: String
    /// The linked note as the link names it, without `.md`: a path from the vault's top, or only a name if Obsidian rewrote it.
    let target: String
    let blockID: String?
    /// The list item as written, without the `>` before it.
    let item: String

    var sentence: String { before + marked + after }

    func hasSameText(as other: SavedSentence) -> Bool {
        before == other.before && marked == other.marked && after == other.after
    }

    /// Whether both are the same sentence of the same source, also when only one has its block id yet.
    func isSameSentence(as other: SavedSentence) -> Bool {
        hasSameText(as: other) && target == other.target && (blockID == nil || other.blockID == nil || blockID == other.blockID)
    }

    /// Whether the link leads to the note at `path`, such as `sources/Prova.md`.
    func links(to path: String) -> Bool {
        let note = Self.withoutExtension(path).precomposedStringWithCanonicalMapping.lowercased()
        let link = target.precomposedStringWithCanonicalMapping.lowercased()
        return note == link || note.hasSuffix("/" + link)
    }

    static func withoutExtension(_ path: String) -> String {
        path.hasSuffix(".md") ? String(path.dropLast(3)) : path
    }
}

nonisolated extension SavedSentence {
    /// The line for one of the user's sentences. Nil when it has no source, or the source's name cannot be linked to.
    init?(_ example: WordExample) {
        guard let path = example.notePath else { return nil }
        let target = Self.withoutExtension(path).precomposedStringWithCanonicalMapping
        guard !target.contains(where: { "#^[]|".contains($0) }) else { return nil }

        var parts: (String, String, String)
        if let range = example.emphasizedRange {
            parts = (String(example.sentence[..<range.lowerBound]), String(example.sentence[range]),
                     String(example.sentence[range.upperBound...]))
        } else {
            parts = ("", example.emphasizedText, "")
        }
        // Spaces at the edges of the marked text go outside it: Markdown does not read `** a**` as bold.
        let marked = MarkdownText.oneLine(parts.1)
        guard !marked.isEmpty else { return nil }
        if parts.1.first?.isWhitespace == true { parts.0 += " " }
        if parts.1.last?.isWhitespace == true { parts.2 = " " + parts.2 }
        let before = String(MarkdownText.singleSpaced(parts.0).drop { $0 == " " })
        let after = String(MarkdownText.singleSpaced(parts.2).reversed().drop { $0 == " " }.reversed())

        let label = target.split(separator: "/").last.map(String.init) ?? target
        let block = example.blockID.map { "#^\($0)" } ?? ""
        let text = MarkdownText.escaped(before) + "**" + MarkdownText.escaped(marked) + "**" + MarkdownText.escaped(after)
        self.init(before: before, marked: marked, after: after, target: target, blockID: example.blockID,
                  item: "- \"\(text)\" [[\(target)\(block)|\(label)]]")
    }

    /// Reads a list item. Nil when it is not a sentence with bold text and a link.
    init?(item: String) {
        guard item.count > 2, "-*+".contains(item.first!), item.dropFirst().first?.isWhitespace == true,
              // The first link is the source: brackets in the sentence are escaped, and the user's notes come after.
              let open = item.range(of: "[["),
              let close = item.range(of: "]]", range: open.upperBound..<item.endIndex) else { return nil }
        var link = String(item[open.upperBound..<close.lowerBound])
        if let bar = link.firstIndex(of: "|") { link = String(link[..<bar]) }
        var block: String?
        if let hash = link.firstIndex(of: "#") {
            let place = link[link.index(after: hash)...]
            if place.hasPrefix("^") { block = String(place.dropFirst()) }
            link = String(link[..<hash])
        }
        let target = Self.withoutExtension(link.trimmingCharacters(in: .whitespaces))
        guard !target.isEmpty else { return nil }

        var text = item[item.index(after: item.startIndex)..<open.lowerBound].trimmingCharacters(in: .whitespaces)
        if let first = text.first, "\"“«".contains(first) { text.removeFirst() }
        if let last = text.last, "\"”»".contains(last) { text.removeLast() }
        guard let parts = MarkdownText.boldParts(text) else { return nil }
        self.init(before: parts.before, marked: parts.bold, after: parts.after, target: target, blockID: block, item: item)
    }
}

/// A meaning the user chose, with the sentences saved under it.
nonisolated struct SavedMeaning: Hashable, Sendable {
    let definition: String
    let sentences: [SavedSentence]
    /// The lasting id that the review history knows it by; nil while it has none.
    var id: String? = nil
}

/// A file in `words`, as read from the vault.
nonisolated struct WordFile: Hashable, Sendable {
    let note: VaultNote
    let name: WordName
    let meanings: [SavedMeaning]
    /// `radica_word_id`.
    let wordID: String
    var modified: Date? = nil
    /// The notes in the vault that its links lead to, by the link's target.
    var linkedPaths: [String: String] = [:]

    /// Nil when the file is not one of Radica's.
    init?(note: VaultNote, text: String, modified: Date? = nil, linkedPaths: [String: String] = [:]) {
        guard let layout = WordFileLayout(text) else { return nil }
        self.note = note
        let title = note.url.deletingPathExtension().lastPathComponent
        let name = layout.name
        self.name = name.lemma.isEmpty
            ? WordName(lemma: title, kind: name.kind, gender: name.gender, auxiliary: name.auxiliary, root: name.root) : name
        self.meanings = layout.meanings
        self.wordID = layout.wordID
        self.modified = modified
        self.linkedPaths = linkedPaths
    }
}

/// Text on one line that Markdown shows as it is, and that reads back the same.
nonisolated enum MarkdownText {
    static func singleSpaced(_ text: String) -> String {
        var result = ""
        for character in text {
            if !character.isWhitespace { result.append(character) } else if result.last != " " { result.append(" ") }
        }
        return result
    }

    static func oneLine(_ text: String) -> String {
        singleSpaced(text).trimmingCharacters(in: .whitespaces)
    }

    static func escaped(_ text: String) -> String {
        var result = ""
        var previous: Character?
        for character in text {
            // `=`, `~` and `%` mean something only in pairs.
            if "\\*_[]`<#^$".contains(character) || ("=~%".contains(character) && previous == character) { result += "\\" }
            result.append(character)
            previous = character
        }
        return result
    }

    /// `escaped`, for text that starts a line, where a list, a quote or a number would begin.
    static func escapedLine(_ text: String) -> String {
        let result = escaped(text)
        guard let first = result.first else { return result }
        if "-+>".contains(first) { return "\\" + result }
        let digits = result.prefix { $0.isASCII && $0.isNumber }
        if !digits.isEmpty, let next = result.dropFirst(digits.count).first, ".)".contains(next) {
            return digits + "\\" + result.dropFirst(digits.count)
        }
        return result
    }

    static func unescaped(_ text: String) -> String {
        characters(text).map { String($0.character) }.joined()
    }

    /// The text around the first bold part, without marks.
    static func boldParts(_ text: String) -> (before: String, bold: String, after: String)? {
        let all = characters(text)
        func mark(from start: Int) -> Int? {
            guard start < all.count else { return nil }
            return (start..<all.count).first { index in
                index + 1 < all.count && [all[index], all[index + 1]].allSatisfy { $0.character == "*" && !$0.isEscaped }
            }
        }
        guard let open = mark(from: 0), let close = mark(from: open + 2), close > open + 2 else { return nil }
        func plain(_ range: Range<Int>) -> String { String(all[range].map(\.character)) }
        return (plain(0..<open), plain(open + 2..<close), plain(close + 2..<all.count))
    }

    private static func characters(_ text: String) -> [(character: Character, isEscaped: Bool)] {
        var result: [(Character, Bool)] = []
        var isEscaped = false
        for character in text {
            if isEscaped {
                if !(character.isASCII && (character.isPunctuation || character.isSymbol)) { result.append(("\\", false)) }
                result.append((character, true))
                isEscaped = false
            } else if character == "\\" {
                isEscaped = true
            } else {
                result.append((character, false))
            }
        }
        if isEscaped { result.append(("\\", false)) }
        return result
    }
}
