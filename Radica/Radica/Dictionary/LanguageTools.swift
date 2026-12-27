import Foundation
import NaturalLanguage

/// How the language tools read one word in its sentence.
nonisolated struct WordReading: Hashable, Sendable {
    /// The word as written.
    let surface: String
    /// The dictionary form the tools propose, if they have one.
    let lemma: String?
    /// How the tools read the word in the sentence, if they could tell.
    let kind: EntryKind?
}

/// What the app asks of Apple's language tools, so tests can stand in for them.
nonisolated protocol LanguageTools: Sendable {
    /// Reads every word inside `range` of `sentence`, looking at the whole sentence for context.
    func readings(in sentence: String, range: Range<String.Index>) -> [WordReading]
}

/// Apple's on-device language tools (`NLTagger`) for Italian.
nonisolated struct AppleLanguageTools: LanguageTools {
    /// Asks Apple for the Italian language data, which a device may not have until an app asks. Apple
    /// downloads it; nothing from the vault is sent. Without it the tools give no readings.
    /// Returns what happened for each scheme, such as "lemma: available".
    @discardableResult
    static func requestLanguageData() async -> [String] {
        var outcomes: [String] = []
        for (name, scheme) in [("lemma", NLTagScheme.lemma), ("part of speech", .lexicalClass)] {
            do {
                let result = try await NLTagger.requestAssets(for: .italian, tagScheme: scheme)
                let outcome = switch result {
                case .available: "available"
                case .notAvailable: "not available"
                case .error: "error"
                @unknown default: "unknown"
                }
                outcomes.append("\(name): \(outcome)")
            } catch {
                outcomes.append("\(name): \(error.localizedDescription)")
            }
        }
        return outcomes
    }

    func readings(in sentence: String, range: Range<String.Index>) -> [WordReading] {
        let tagger = NLTagger(tagSchemes: [.lemma, .lexicalClass])
        tagger.string = sentence
        tagger.setLanguage(.italian, range: sentence.startIndex..<sentence.endIndex)
        var result: [WordReading] = []
        tagger.enumerateTags(in: range, unit: .word, scheme: .lexicalClass, options: [.omitWhitespace, .omitPunctuation]) { tag, tokenRange in
            let lemma = tagger.tag(at: tokenRange.lowerBound, unit: .word, scheme: .lemma).0?.rawValue
            result.append(WordReading(surface: String(sentence[tokenRange]), lemma: lemma, kind: Self.kind(of: tag)))
            return true
        }
        return result
    }

    private static func kind(of tag: NLTag?) -> EntryKind? {
        switch tag {
        case .noun: .noun
        case .verb: .verb
        case .adjective: .adjective
        case .adverb: .adverb
        default: nil
        }
    }
}

nonisolated extension Highlight {
    /// The plain sentence and where this highlight sits in it, found from the `==` marks.
    /// Among the marked segments equal to the text, this highlight's own is used, else the first marked segment,
    /// else the first match of the text; nil when the text cannot be found.
    var plainSentenceAndRange: (sentence: String, range: Range<String.Index>)? {
        var plain = ""
        var segments: [Range<String.Index>] = []
        for (index, part) in sentence.components(separatedBy: "==").enumerated() {
            let start = plain.endIndex
            plain += part
            if index % 2 == 1 { segments.append(start..<plain.endIndex) }
        }
        // `start` indexes stay valid only while the string is unchanged, so rebuild them from offsets.
        let offsets = segments.map { (plain.distance(from: plain.startIndex, to: $0.lowerBound), plain.distance(from: plain.startIndex, to: $0.upperBound)) }
        let ranges = offsets.map { plain.index(plain.startIndex, offsetBy: $0.0)..<plain.index(plain.startIndex, offsetBy: $0.1) }
        let same = ranges.filter { plain[$0] == text }
        let own = same.indices.contains(occurrenceInSentence - 1) ? same[occurrenceInSentence - 1] : same.first
        if let match = own ?? ranges.first { return (plain, match) }
        if let found = plain.range(of: text) { return (plain, found) }
        return nil
    }
}
