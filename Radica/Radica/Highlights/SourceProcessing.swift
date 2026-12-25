import Foundation

/// Processing a source: the text edit that marks it as processed and gives its paragraphs block ids.
/// It works on text alone. Files are handled by `SourceProcessor`.
nonisolated enum SourceProcessing {
    /// A note is written only when it has not changed for this long.
    static let quietPeriod: TimeInterval = 180

    // MARK: Frontmatter properties

    /// The value of a frontmatter property, or nil when the note has none.
    static func property(_ key: String, in text: String) -> String? {
        let lines = text.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n")
        guard lines.first?.trimmingCharacters(in: .whitespaces) == "---",
              let end = lines.dropFirst().firstIndex(where: {
                  let line = $0.trimmingCharacters(in: .whitespaces)
                  return line == "---" || line == "..."
              }) else { return nil }
        for line in lines[1..<end] where line.hasPrefix("\(key):") {
            var value = String(line.dropFirst(key.count + 1)).trimmingCharacters(in: .whitespaces)
            if value.count >= 2, let first = value.first, first == "\"" || first == "'", value.last == first {
                value = String(value.dropFirst().dropLast())
            }
            return value.isEmpty ? nil : value
        }
        return nil
    }

    static let sourceIDKey = "radica_source_id"
    /// The name the id had before; it is still read until the note is renamed.
    static let oldSourceIDKey = "radica_id"

    /// The note's id, under its name or else the old one.
    static func sourceID(in text: String) -> String? {
        property(sourceIDKey, in: text) ?? property(oldSourceIDKey, in: text)
    }

    static func timestamp(_ date: Date) -> String {
        formatter().string(from: date)
    }

    static func date(from timestamp: String?) -> Date? {
        timestamp.flatMap { formatter().date(from: $0) }
    }

    private static func formatter() -> ISO8601DateFormatter {
        let formatter = ISO8601DateFormatter()
        formatter.timeZone = .current
        formatter.formatOptions = [.withInternetDateTime, .withColonSeparatorInTimeZone]
        return formatter
    }

    // MARK: Whether a note needs processing

    /// True when the note still has the old property name, or its highlights need marking.
    static func needsProcessing(_ analysis: HighlightParser.Analysis, in text: String) -> Bool {
        renamingOldProperty(in: text) != text || needsMarking(analysis, in: text)
    }

    /// True when a plain paragraph has a highlight and the note has no id,
    /// or one of those paragraphs has no block id. Highlights in lists, quotes and tables never count.
    private static func needsMarking(_ analysis: HighlightParser.Analysis, in text: String) -> Bool {
        guard analysis.hasPlainParagraphHighlight else { return false }
        return !analysis.paragraphsWithoutID.isEmpty || sourceID(in: text) == nil
    }

    // MARK: The edit

    /// The text with `radica_id` renamed where it is, keeping its value and line ending.
    /// It is the same text when there is no old name, or the new one is already there.
    static func renamingOldProperty(in text: String) -> String {
        var lines = text.components(separatedBy: "\n")
        func trimmed(_ line: String) -> String { line.trimmingCharacters(in: .whitespacesAndNewlines) }
        guard let first = lines.first, trimmed(first) == "---",
              let end = lines.dropFirst().firstIndex(where: { trimmed($0) == "---" || trimmed($0) == "..." }),
              !lines[1..<end].contains(where: { $0.hasPrefix("\(sourceIDKey):") }),
              let old = lines[1..<end].firstIndex(where: { $0.hasPrefix("\(oldSourceIDKey):") }),
              property(oldSourceIDKey, in: text) != nil else { return text }
        lines[old] = sourceIDKey + lines[old].dropFirst(oldSourceIDKey.count)
        return lines.joined(separator: "\n")
    }

    /// The processed text. It is the same text when there is nothing to do.
    /// `renewSourceID` gives the note a new `radica_source_id` even if it has one, for a copied note.
    static func process(
        _ text: String,
        now: Date = Date(),
        renewSourceID: Bool = false,
        makeBlockID: () -> String = randomBlockID,
        makeSourceID: () -> String = { UUID().uuidString }
    ) -> String {
        // A rename on its own leaves `radica_processed` alone: it decides which copy keeps the id.
        let renamed = renamingOldProperty(in: text)
        let analysis = HighlightParser.analyze(renamed)
        let needed = needsMarking(analysis, in: renamed)
        guard needed || (renewSourceID && !analysis.highlights.isEmpty) else { return renamed }

        var lines = renamed.components(separatedBy: "\n")
        var taken = blockIDs(in: renamed)
        for index in analysis.paragraphsWithoutID where index < lines.count {
            var id = makeBlockID()
            while taken.contains(id) { id = makeBlockID() }
            taken.insert(id)
            let carriageReturn = lines[index].hasSuffix("\r")
            var line = lines[index]
            if carriageReturn { line.removeLast() }
            // The line keeps every byte it had; a space goes before the id only if there is none.
            let separator = (line.last == " " || line.last == "\t") ? "" : " "
            lines[index] = line + separator + "^" + id + (carriageReturn ? "\r" : "")
        }

        var result = lines.joined(separator: "\n")
        if renewSourceID || property(sourceIDKey, in: result) == nil {
            let id = renewSourceID ? makeSourceID() : sourceID(in: result) ?? makeSourceID()
            result = VaultFiles.settingProperty(sourceIDKey, to: id, in: result)
        }
        return VaultFiles.settingProperty("radica_processed", to: timestamp(now), in: result)
    }

    static func randomBlockID() -> String {
        let characters = Array("abcdefghijklmnopqrstuvwxyz0123456789")
        return String((0..<6).map { _ in characters.randomElement() ?? "a" })
    }

    private static func blockIDs(in text: String) -> Set<String> {
        guard let expression = try? NSRegularExpression(pattern: #"\^([A-Za-z0-9-]+)"#) else { return [] }
        return Set(expression.matches(in: text, range: NSRange(text.startIndex..., in: text)).compactMap {
            Range($0.range(at: 1), in: text).map { String(text[$0]) }
        })
    }

    // MARK: Copied notes

    /// The notes that share a `radica_source_id` with another note, except the one that keeps it: the note
    /// processed first, and the path that sorts first when that is a tie. Notes without highlights are left out.
    static func notesNeedingNewID(in sources: [Source]) -> [Source] {
        let groups = Dictionary(grouping: sources.filter {
            $0.state == .ready && !$0.highlights.isEmpty && $0.sourceID != nil
        }) { $0.sourceID ?? "" }
        return groups.values.flatMap { group -> [Source] in
            group.sorted {
                let first = $0.processedAt ?? .distantFuture
                let second = $1.processedAt ?? .distantFuture
                if first != second { return first < second }
                return $0.note.path.localizedStandardCompare($1.note.path) == .orderedAscending
            }.dropFirst().map { $0 }
        }
    }
}
