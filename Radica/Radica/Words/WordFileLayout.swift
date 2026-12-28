import Foundation

/// The text of a word file, with where its meanings are. Edits change only the lines they need;
/// everything else, such as the user's notes and properties, stays as it is.
nonisolated struct WordFileLayout {
    static let idKey = "radica_word_id"
    static let schema = "word-schema-1"
    private static let boxHeader = "[!abstract]+ Esempi"

    private struct Line {
        /// The line as in the file, without its line ending.
        var raw: String
        /// The `>` marks and spaces at its start.
        var prefix: Substring { raw.prefix { $0 == ">" || $0 == " " || $0 == "\t" } }
        var body: String { raw.dropFirst(prefix.count).trimmingCharacters(in: .whitespaces) }
        var isQuoted: Bool { prefix.contains(">") }
        var isBlank: Bool { body.isEmpty }
        var isHeading: Bool {
            let marks = body.prefix { $0 == "#" }.count
            return (1...6).contains(marks) && (body.count == marks || body.dropFirst(marks).first == " ")
        }
        var isMeaningHeading: Bool { body.hasPrefix("### Senso") }
        var isBoxStart: Bool { body.hasPrefix("[!") }
        var isItem: Bool {
            guard let first = body.first, "-*+".contains(first) else { return false }
            return body.dropFirst().first == " "
        }
    }

    private struct Section {
        let heading: Int
        /// The lines of the definition; empty when there is none.
        let definitionLines: Range<Int>
        let definition: String
        /// The block id at the end of the definition.
        let id: String?
        let sentences: [(line: Int, sentence: SavedSentence)]
        /// Where the meaning ends inside its box.
        let end: Int
    }

    private var lines: [Line]
    private let usesCRLF: Bool
    /// The first line after the properties.
    private var bodyStart: Int
    private var properties: [String: [String]]

    /// Nil when the text has no `radica_word_id`.
    init?(_ text: String) {
        usesCRLF = text.contains("\r\n")
        lines = text.components(separatedBy: "\n").map { Line(raw: $0.hasSuffix("\r") ? String($0.dropLast()) : $0) }
        func isFence(_ line: Line) -> Bool { ["---", "..."].contains(line.raw.trimmingCharacters(in: .whitespaces)) }
        guard lines[0].raw.trimmingCharacters(in: .whitespaces) == "---",
              let end = lines.dropFirst().firstIndex(where: isFence) else { return nil }
        bodyStart = end + 1
        properties = Self.properties(lines[1..<end].map(\.raw))
        guard properties[Self.idKey]?.first?.isEmpty == false else { return nil }
    }

    var text: String { lines.map(\.raw).joined(separator: usesCRLF ? "\r\n" : "\n") }

    var wordID: String { properties[Self.idKey]?.first ?? "" }

    var name: WordName {
        func list(_ key: String) -> String? {
            let values = (properties[key] ?? []).flatMap { $0.split(separator: ",") }
                .map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
            return values.isEmpty ? nil : values.joined(separator: ",")
        }
        return WordName(lemma: properties["lemma"]?.first ?? "",
                        kind: properties["part_of_speech"]?.first.flatMap(EntryKind.init(rawValue:)),
                        gender: list("gender"), auxiliary: list("auxiliary"), root: root)
    }

    /// The user may have made it a link to the word's file.
    private var root: String? {
        var root = properties["root"]?.first ?? ""
        if root.contains("[") {
            // `[[words/corpo|corpo]]` or `[[potere (s.)]]`: the file's name without what Radica adds to it.
            let target = root.replacing(/[\[\]]/, with: "").prefix { $0 != "|" && $0 != "#" }
            root = SavedSentence.withoutExtension(String(target.split(separator: "/").last ?? "")).replacing(/\s\([^)]*\)(\s\d+)?$/, with: "")
        }
        root = MarkdownText.oneLine(root)
        return root.isEmpty ? nil : root
    }

    var meanings: [SavedMeaning] {
        sections.map { SavedMeaning(definition: $0.definition, sentences: $0.sentences.map(\.sentence), id: $0.id) }
    }

    // MARK: Writing

    /// The text of a new file, with no meanings yet.
    static func newFile(_ name: WordName, id: String = randomID()) -> String {
        var lines = ["---", "radica_schema: \(schema)", "\(idKey): \(id)", "lemma: \(yaml(name.lemma))"]
        if let root = name.root { lines.append("root: \(yaml(root))") }
        if let kind = name.kind { lines.append("part_of_speech: \(kind.rawValue)") }
        if name.kind == .noun, let gender = name.gender {
            lines.append("gender: \(gender.replacingOccurrences(of: ",", with: ", "))")
        }
        if name.kind == .verb, let auxiliary = name.auxiliary {
            lines.append("auxiliary:")
            lines += auxiliary.split(separator: ",").map { "  - \($0)" }
        }
        return (lines + ["---", "> \(boxHeader)", ""]).joined(separator: "\n")
    }

    static func randomID(length: Int = 8) -> String {
        let characters = Array("abcdefghijklmnopqrstuvwxyz0123456789")
        return String((0..<length).map { _ in characters.randomElement() ?? "a" })
    }

    /// Records the word this one comes from, in place of an earlier one.
    mutating func setRoot(_ root: String) {
        guard self.root != root else { return }
        let end = bodyStart - 1
        // A property's own line and the lines of its list, without the empty lines and comments between them.
        func valueLines(of key: String) -> [Int] {
            guard let start = (1..<end).first(where: { lines[$0].raw.hasPrefix(key + ":") }) else { return [] }
            var result = [start]
            for index in start + 1..<end {
                let raw = lines[index].raw, text = raw.trimmingCharacters(in: .whitespaces)
                if text.isEmpty || text.hasPrefix("#") { continue }
                guard raw.first?.isWhitespace == true || text.hasPrefix("- ") else { break }
                result.append(index)
            }
            return result
        }
        let line = Line(raw: "root: \(Self.yaml(root))")
        let old = valueLines(of: "root")
        if let first = old.first {
            lines[first] = line
            for index in old.dropFirst().reversed() { lines.remove(at: index) }
            bodyStart -= old.count - 1
        } else {
            lines.insert(line, at: valueLines(of: "lemma").last.map { $0 + 1 } ?? end)
            bodyStart += 1
        }
        properties["root"] = [root]
    }

    /// Writes a meaning's id at the end of its definition, in place of `old`. Nothing changes when the file
    /// no longer has a meaning with this definition and `old` as its id.
    mutating func setID(_ id: String, of definition: String, replacing old: String?) {
        // Of two with the same id, the first keeps it.
        guard let section = sections.last(where: { $0.definition == definition && $0.id == old }),
              let line = section.definitionLines.last else { return }
        var raw = lines[line].raw
        if old != nil, let mark = raw.range(of: Self.idPattern, options: .regularExpression) { raw.removeSubrange(mark) }
        while raw.last?.isWhitespace == true { raw.removeLast() }
        lines[line].raw = raw + " ^" + id
    }

    /// Adds a sentence under the meaning with this definition, which is added when the file does not have it.
    mutating func add(_ sentence: SavedSentence, to definition: String) {
        let definition = MarkdownText.oneLine(definition)
        guard let section = sections.first(where: { $0.definition == definition }) else {
            return addMeaning(definition, with: sentence)
        }
        guard !section.sentences.contains(where: { $0.sentence.item == sentence.item }) else { return }
        if let last = section.sentences.last?.line {
            insert([lines[last].prefix + sentence.item], at: last + 1)
        } else {
            let last = section.definitionLines.last ?? section.heading
            let prefix = Self.prefix(like: lines[last])
            let next = last + 1
            if next < section.end, lines[next].isBlank {
                insert([prefix + sentence.item], at: next + 1)
            } else {
                insert([Self.blank(prefix), prefix + sentence.item], at: next)
            }
        }
    }

    /// Removes a sentence. A meaning left without sentences goes too when its definition is one of `dictionary`
    /// and nothing else is written under it.
    mutating func remove(_ sentence: SavedSentence, dictionary: [String]) {
        while let section = sections.first(where: { $0.sentences.contains { $0.sentence.item == sentence.item } }),
              let line = section.sentences.first(where: { $0.sentence.item == sentence.item })?.line {
            lines.remove(at: line)
            let known = dictionary.map(MarkdownText.oneLine)
            guard section.sentences.count == 1, known.contains(section.definition),
                  let emptied = sections.first(where: { $0.heading == section.heading }) else { continue }
            let hasOtherText = (emptied.heading + 1..<emptied.end).contains {
                !emptied.definitionLines.contains($0) && !lines[$0].isBlank
            }
            // Text that lost its `>` just after the meaning still belongs to it.
            let next = emptied.end < lines.count ? lines[emptied.end] : nil
            let isFollowedByText = next.map { !$0.isBlank && !$0.isHeading && !$0.isBoxStart && !$0.isQuoted } ?? false
            guard !hasOtherText, !isFollowedByText else { continue }
            var start = emptied.heading
            let isLast = next.map { !$0.isMeaningHeading } ?? true
            if isLast, start > bodyStart, lines[start - 1].isBlank, lines[start - 1].isQuoted { start -= 1 }
            lines.removeSubrange(start..<emptied.end)
        }
    }

    private mutating func addMeaning(_ definition: String, with sentence: SavedSentence) {
        let all = sections
        let number = (all.compactMap { Int(lines[$0.heading].body.dropFirst(9).trimmingCharacters(in: .whitespaces)) }.max() ?? 0) + 1
        let place: Int, prefix: String, needsSpace: Bool
        if let last = all.last {
            (place, prefix, needsSpace) = (last.end, Self.prefix(like: lines[last.heading]), true)
        } else if let box = lines.indices.dropFirst(bodyStart).first(where: { lines[$0].isBoxStart && lines[$0].body.contains("Esempi") }) {
            (place, prefix, needsSpace) = (box + 1, Self.prefix(like: lines[box]), false)
        } else {
            // The box was deleted: a new one goes at the end of the file.
            while lines.count > bodyStart, lines.last?.raw.isEmpty == true { lines.removeLast() }
            if lines.count > bodyStart { lines.append(Line(raw: "")) }
            lines += [Line(raw: "> \(Self.boxHeader)"), Line(raw: "")]
            (place, prefix, needsSpace) = (lines.count - 1, "> ", false)
        }
        var added = [prefix + "### Senso \(number)", prefix + MarkdownText.escapedLine(definition), Self.blank(prefix),
                     prefix + sentence.item]
        if needsSpace, !lines[place - 1].isBlank { added.insert(Self.blank(prefix), at: 0) }
        insert(added, at: place)
        // A line straight after the box would be read as part of it.
        let next = place + added.count
        if next < lines.count, !lines[next].isBlank, !lines[next].isQuoted, !lines[next].isHeading { insert([""], at: next) }
    }

    private mutating func insert(_ new: [String], at index: Int) {
        lines.insert(contentsOf: new.map(Line.init(raw:)), at: index)
    }

    private static func prefix(like line: Line) -> String {
        line.isQuoted ? String(line.prefix.reversed().drop { $0 != ">" }.reversed()) + " " : ""
    }

    private static func blank(_ prefix: String) -> String { prefix.trimmingCharacters(in: .whitespaces) }

    // MARK: Reading

    private var sections: [Section] {
        let headings = lines.indices.dropFirst(bodyStart).filter { lines[$0].isMeaningHeading }
        return headings.map { heading in
            let limit = lines.indices.dropFirst(heading + 1).first {
                lines[$0].isHeading || lines[$0].isBoxStart || (lines[heading].isQuoted && endsBox(at: $0))
            } ?? lines.count
            let inside = heading + 1..<limit
            var definition = heading + 1..<heading + 1
            if let start = inside.first(where: { !lines[$0].isBlank }), !lines[start].isItem {
                let end = (start..<limit).first { lines[$0].isBlank || lines[$0].isItem } ?? limit
                definition = start..<end
            }
            let sentences = inside.compactMap { index in
                lines[index].isItem ? SavedSentence(item: lines[index].body).map { (line: index, sentence: $0) } : nil
            }
            // The meaning's own lines, then the rest of its box; without `>` marks, up to the last line with text.
            var end = max(heading, definition.last ?? heading, sentences.last?.line ?? heading) + 1
            if lines[heading].isQuoted {
                while end < limit, lines[end].isQuoted { end += 1 }
            } else {
                end = ((end - 1..<limit).last { !lines[$0].isBlank } ?? end - 1) + 1
            }
            let (text, id) = Self.definition(definition.map { lines[$0].body })
            return Section(heading: heading, definitionLines: definition, definition: text, id: id, sentences: sentences, end: end)
        }
    }

    /// Whether the box ends at this line: an empty line without `>`, unless more of the box follows it.
    private func endsBox(at index: Int) -> Bool {
        guard lines[index].isBlank, !lines[index].isQuoted else { return false }
        return lines[index...].first { !$0.isBlank }?.isQuoted != true
    }

    private static let idPattern = #"(^|\s)\^[A-Za-z0-9-]+\s*$"#

    /// A block id at the end is a mark for links and the meaning's id, not part of the text.
    private static func definition(_ lines: [String]) -> (text: String, id: String?) {
        var text = lines.joined(separator: " ")
        var id: String?
        if let mark = text.range(of: idPattern, options: .regularExpression) {
            id = String(text[mark].trimmingCharacters(in: .whitespaces).dropFirst())
            text.removeSubrange(mark)
        }
        return (MarkdownText.oneLine(MarkdownText.unescaped(text)), id)
    }

    /// The properties, each with its value or its list of values.
    private static func properties(_ lines: [String]) -> [String: [String]] {
        var result: [String: [String]] = [:]
        var key: String?
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("#") { continue }
            if let current = key, trimmed.hasPrefix("- ") {
                result[current, default: []].append(value(String(trimmed.dropFirst(2))))
            } else if line.first?.isWhitespace != true, let colon = line.firstIndex(of: ":") {
                let name = String(line[..<colon])
                key = name
                var text = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
                if text.hasPrefix("["), text.hasSuffix("]") {
                    text = String(text.dropFirst().dropLast())
                    result[name] = text.split(separator: ",").map { value(String($0)) }
                } else {
                    result[name] = text.isEmpty ? [] : [value(text)]
                }
            }
        }
        return result
    }

    private static func value(_ text: String) -> String {
        let text = text.trimmingCharacters(in: .whitespaces)
        guard text.count >= 2, let quote = text.first, quote == text.last, quote == "\"" || quote == "'" else { return text }
        let inside = String(text.dropFirst().dropLast())
        return quote == "'" ? inside.replacingOccurrences(of: "''", with: "'") : MarkdownText.unescaped(inside)
    }

    /// Quotes a value that YAML would not read as plain text.
    private static func yaml(_ text: String) -> String {
        let plain = text.allSatisfy { $0.isLetter || $0 == " " || $0 == "'" } && text.first?.isLetter == true
        let reserved = ["true", "false", "yes", "no", "on", "off", "null", "y", "n"].contains(text.lowercased())
        if plain && !reserved { return text }
        return "\"" + text.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") + "\""
    }
}
