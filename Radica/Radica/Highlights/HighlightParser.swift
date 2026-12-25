import Foundation
import NaturalLanguage

/// Finds the `==highlights==` in a note's text. It works on text alone, so it needs no files.
nonisolated enum HighlightParser {
    /// Stand-ins for the opening and closing `==` of a real highlight while the text is cleaned.
    private static let open = "\u{E000}"
    private static let close = "\u{E001}"

    struct Block: Equatable {
        var kind: BlockKind
        var lines: [String]
        /// The line of the note (counted from 0) where the block ends.
        var lastLine: Int
    }

    /// What reading a note finds: its highlights, and the plain paragraphs with a highlight but no block id.
    struct Analysis: Equatable {
        var highlights: [Highlight] = []
        /// The last line of each plain paragraph that has a highlight and no block id.
        var paragraphsWithoutID: [Int] = []
        /// Whether some plain paragraph has a highlight.
        var hasPlainParagraphHighlight = false
    }

    static func highlights(in note: String) -> [Highlight] {
        analyze(note).highlights
    }

    static func analyze(_ note: String) -> Analysis {
        var analysis = Analysis()
        for block in blocks(in: note) {
            let found = highlights(in: block)
            guard let first = found.first else { continue }
            analysis.highlights += found
            if block.kind == .paragraph {
                analysis.hasPlainParagraphHighlight = true
                if first.blockID == nil { analysis.paragraphsWithoutID.append(block.lastLine) }
            }
        }
        return analysis
    }

    // MARK: Blocks

    /// The note's body split into blocks. Frontmatter, code blocks and math blocks are left out.
    static func blocks(in note: String) -> [Block] {
        let lines = note.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n")
        var start = 0
        if lines.first?.trimmingCharacters(in: .whitespaces) == "---",
           let end = lines.dropFirst().firstIndex(where: {
               let line = $0.trimmingCharacters(in: .whitespaces)
               return line == "---" || line == "..."
           }) {
            start = end + 1
        }

        var blocks: [Block] = []
        var current: Block?
        var fence: (character: Character, length: Int)?
        var inMath = false
        func flush() {
            if let block = current { blocks.append(block) }
            current = nil
        }

        for (offset, line) in lines[start...].enumerated() {
            let number = start + offset
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if let open = fence {
                // Only a line of nothing but the fence, as long as the opening one, ends the block.
                if trimmed.count >= open.length, trimmed.allSatisfy({ $0 == open.character }) { fence = nil }
                continue
            }
            if inMath {
                if trimmed.hasSuffix("$$") { inMath = false }
                continue
            }
            if let first = trimmed.first, first == "`" || first == "~" {
                let length = trimmed.prefix { $0 == first }.count
                if length >= 3 {
                    flush()
                    fence = (first, length)
                    continue
                }
            }
            if trimmed.hasPrefix("$$") {
                flush()
                if !(trimmed.count > 3 && trimmed.hasSuffix("$$")) { inMath = true }
                continue
            }
            if trimmed.isEmpty || isRule(trimmed) || isTableSeparator(trimmed) {
                flush()
                continue
            }
            let (kind, content) = classify(line)
            switch kind {
            case .heading, .listItem, .tableRow:
                flush()
                current = Block(kind: kind, lines: [content], lastLine: number)
            case .quote:
                if current?.kind == .quote {
                    current?.lines.append(content)
                    current?.lastLine = number
                } else {
                    flush()
                    current = Block(kind: .quote, lines: [content], lastLine: number)
                }
            case .paragraph:
                if let kind = current?.kind, kind == .paragraph || kind == .listItem || kind == .quote {
                    current?.lines.append(content)
                    current?.lastLine = number
                } else {
                    flush()
                    current = Block(kind: .paragraph, lines: [content], lastLine: number)
                }
            }
        }
        flush()
        return blocks
    }

    private static func classify(_ line: String) -> (BlockKind, String) {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        if let match = firstMatch(#"^#{1,6}\s+(.*)$"#, in: trimmed) {
            return (.heading, match[1])
        }
        if trimmed.hasPrefix(">") {
            return (.quote, replacing(#"^(>\s?)+"#, with: "", in: trimmed))
        }
        if let match = firstMatch(#"^([-*+]|\d{1,9}[.)])\s+(.*)$"#, in: trimmed) {
            return (.listItem, replacing(#"^\[[ xX]\]\s*"#, with: "", in: match[2]))
        }
        if trimmed.hasPrefix("|") {
            return (.tableRow, trimmed.replacingOccurrences(of: "|", with: " "))
        }
        return (.paragraph, trimmed)
    }

    private static func isRule(_ line: String) -> Bool {
        firstMatch(#"^(-{3,}|\*{3,}|_{3,})$"#, in: line) != nil
    }

    private static func isTableSeparator(_ line: String) -> Bool {
        line.hasPrefix("|") && line.allSatisfy { "|-: ".contains($0) }
    }

    // MARK: Highlights in a block

    static func highlights(in block: Block) -> [Highlight] {
        var raw = block.lines.joined(separator: " ")
        // A block id at the end of the block is not text to read.
        var blockID: String?
        if let match = firstMatch(#"(?:^|\s)\^([A-Za-z0-9-]+)\s*$"#, in: raw) {
            blockID = match[1]
            raw = replacing(#"(?:^|\s)\^[A-Za-z0-9-]+\s*$"#, with: "", in: raw)
        }
        let marked = markHighlights(in: raw)
        guard marked.contains(open) else { return [] }
        let readable = readableText(marked)
        let sentences = sentenceRanges(of: readable)
        let paragraph = withoutMarkers(readable)

        var found: [Highlight] = []
        var seen: [String: Int] = [:]
        var openIndex: String.Index?
        var seenInSentence: [String.Index: [String: Int]] = [:]
        for index in readable.indices {
            let character = String(readable[index])
            if character == open {
                openIndex = index
            } else if character == close, let from = openIndex {
                openIndex = nil
                let text = withoutMarkers(String(readable[readable.index(after: from)..<index]))
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                guard !text.isEmpty else { continue }
                let first = sentences.first { $0.contains(from) } ?? readable.startIndex..<readable.endIndex
                let last = sentences.first { $0.contains(index) || $0.upperBound == index } ?? first
                // The sentence keeps its highlights as ==text==, so they can be shown where they are.
                let sentence = String(readable[first.lowerBound..<last.upperBound])
                    .replacingOccurrences(of: open, with: "==")
                    .replacingOccurrences(of: close, with: "==")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                seen[text, default: 0] += 1
                seenInSentence[first.lowerBound, default: [:]][text, default: 0] += 1
                found.append(Highlight(
                    text: text, sentence: sentence, paragraph: paragraph, blockKind: block.kind,
                    blockID: blockID, occurrence: seen[text] ?? 1,
                    occurrenceInSentence: seenInSentence[first.lowerBound]?[text] ?? 1))
            }
        }
        return found
    }

    /// Replaces the `==` of each real highlight with private markers. `==` inside code, math,
    /// link addresses and tags is left alone, and so is `==` that is not a highlight.
    private static func markHighlights(in raw: String) -> String {
        let units = Array(raw.utf16)
        let protected = protectedMask(for: raw)
        var output: [UInt16] = []
        var index = 0
        let equals = UInt16(UInt8(ascii: "="))
        while index < units.count {
            if units[index] == equals, index + 1 < units.count, units[index + 1] == equals, !protected[index],
               let end = closingIndex(in: units, protected: protected, from: index + 2) {
                output += Array(open.utf16) + units[(index + 2)..<end] + Array(close.utf16)
                index = end + 2
            } else {
                output.append(units[index])
                index += 1
            }
        }
        return String(decoding: output, as: UTF16.self)
    }

    /// Where the `==` that closes a highlight starting at `start` is, if the text there is a highlight.
    private static func closingIndex(in units: [UInt16], protected: [Bool], from start: Int) -> Int? {
        let equals = UInt16(UInt8(ascii: "="))
        guard start < units.count, units[start] != equals, !isSpace(units[start]) else { return nil }
        var index = start
        while index + 1 < units.count {
            if units[index] == equals, units[index + 1] == equals, !protected[index], !protected[index + 1] {
                return isSpace(units[index - 1]) ? nil : index
            }
            index += 1
        }
        return nil
    }

    private static func isSpace(_ unit: UInt16) -> Bool {
        unit == 0x20 || unit == 0x09 || unit == 0xA0
    }

    /// Marks the places where `==` means nothing: code, math, link addresses, bare addresses and tags.
    private static func protectedMask(for raw: String) -> [Bool] {
        let units = Array(raw.utf16)
        var mask = [Bool](repeating: false, count: units.count)
        func protect(_ range: Range<Int>) {
            for index in range where index < mask.count { mask[index] = true }
        }
        let backtick = UInt16(UInt8(ascii: "`"))
        let dollar = UInt16(UInt8(ascii: "$"))

        var index = 0
        while index < units.count {
            if units[index] == backtick {
                var run = 0
                while index + run < units.count, units[index + run] == backtick { run += 1 }
                var search = index + run
                var closed = false
                while search < units.count {
                    if units[search] == backtick {
                        var length = 0
                        while search + length < units.count, units[search + length] == backtick { length += 1 }
                        if length == run {
                            protect(index..<(search + length))
                            index = search + length
                            closed = true
                            break
                        }
                        search += length
                    } else {
                        search += 1
                    }
                }
                if !closed { index += run }
            } else if units[index] == dollar, index + 1 < units.count, !isSpace(units[index + 1]) {
                var search = index + 1
                var end: Int?
                while search < units.count {
                    if units[search] == dollar, !isSpace(units[search - 1]) {
                        end = search
                        break
                    }
                    search += 1
                }
                if let end {
                    protect(index..<(end + 1))
                    index = end + 1
                } else {
                    index += 1
                }
            } else {
                index += 1
            }
        }
        for pattern in [#"\]\([^)]*\)"#, #"https?://[^\s<>)\]]+"#, #"<[A-Za-z/!][^>]*>"#] {
            for match in matches(pattern, in: raw) {
                protect(match.location..<(match.location + match.length))
            }
        }
        return mask
    }

    // MARK: Readable text and sentences

    /// The text without link addresses, images, footnote marks, tags and emphasis marks.
    static func readableText(_ text: String) -> String {
        var result = text
        let rules: [(String, String)] = [
            (#"!\[\[[^\]]*\]\]"#, ""),
            (#"!\[[^\]]*\]\([^)]*\)"#, ""),
            (#"\[\^[^\]]*\]"#, ""),
            (#"\[\[([^\]|]*)\|([^\]]*)\]\]"#, "$2"),
            (#"\[\[([^\]|#]*)[^\]]*\]\]"#, "$1"),
            (#"\[([^\]]*)\]\([^)]*\)"#, "$1"),
            (#"<[A-Za-z/!][^>]*>"#, ""),
            (#"`"#, ""),
            (#"\*\*|__|~~|\*"#, ""),
            (#"(?<!\w)_|_(?!\w)"#, ""),
            (#"\s+"#, " "),
        ]
        for (pattern, template) in rules {
            result = replacing(pattern, with: template, in: result)
        }
        return result.trimmingCharacters(in: .whitespaces)
    }

    private static func withoutMarkers(_ text: String) -> String {
        text.replacingOccurrences(of: open, with: "").replacingOccurrences(of: close, with: "")
    }

    /// Italian sentences, with titles such as "sig." and "dott." kept inside their sentence.
    private static func sentenceRanges(of text: String) -> [Range<String.Index>] {
        let tokenizer = NLTokenizer(unit: .sentence)
        tokenizer.setLanguage(.italian)
        tokenizer.string = text
        var ranges: [Range<String.Index>] = []
        tokenizer.enumerateTokens(in: text.startIndex..<text.endIndex) { range, _ in
            if let previous = ranges.last,
               endsWithTitle(String(text[previous])),
               text[range].trimmingCharacters(in: .whitespaces).first?.isUppercase == true {
                ranges[ranges.count - 1] = previous.lowerBound..<range.upperBound
            } else {
                ranges.append(range)
            }
            return true
        }
        return ranges
    }

    private static func endsWithTitle(_ sentence: String) -> Bool {
        let titles = "sig|sigg|sig\\.ra|dott|dott\\.ssa|dr|prof|prof\\.ssa|ing|avv|arch|rag|geom|on|cav|sen|gen|col|mons|fig|ca"
        return firstMatch("(?i)(^|[\\s(\u{E000}\u{E001}])(\(titles))\\.\\s*$", in: sentence) != nil
    }

    // MARK: Regular expression helpers

    private static func matches(_ pattern: String, in text: String) -> [NSRange] {
        guard let expression = try? NSRegularExpression(pattern: pattern) else { return [] }
        return expression.matches(in: text, range: NSRange(text.startIndex..., in: text)).map(\.range)
    }

    private static func firstMatch(_ pattern: String, in text: String) -> [String]? {
        guard let expression = try? NSRegularExpression(pattern: pattern),
              let match = expression.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) else { return nil }
        return (0..<match.numberOfRanges).map { index in
            Range(match.range(at: index), in: text).map { String(text[$0]) } ?? ""
        }
    }

    private static func replacing(_ pattern: String, with template: String, in text: String) -> String {
        guard let expression = try? NSRegularExpression(pattern: pattern) else { return text }
        return expression.stringByReplacingMatches(
            in: text, range: NSRange(text.startIndex..., in: text), withTemplate: template)
    }
}
