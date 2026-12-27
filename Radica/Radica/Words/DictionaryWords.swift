import Foundation

/// What the dictionary has for a word named by its dictionary form and part of speech.
nonisolated struct DictionaryData: Hashable, Sendable {
    var definitions: [String] = []
    var forms: [WordForm] = []
    var origin: String? = nil
    var hasEntry = false
}

nonisolated enum DictionaryWords {
    /// The entries of a word, in dictionary order. A reflexive verb without a definition of its own uses the plain verb.
    static func entries(of name: WordName, in dictionary: WordDictionary) -> [DictionaryEntry] {
        let own = dictionary.entries(word: name.lemma).filter { $0.kind == name.kind }
        if name.kind == .verb, name.lemma.hasSuffix("rsi"), own.allSatisfy({ dictionary.senses(of: $0).isEmpty }),
           let plain = HighlightResolver.attachedReflexive(name.lemma, in: dictionary)?.entry,
           own.isEmpty || !dictionary.senses(of: plain).isEmpty {
            return [plain]
        }
        return own
    }

    /// Every definition of a word, without repeats: its own, or its root's when the dictionary does not have the word.
    static func definitions(of name: WordName, in dictionary: WordDictionary) -> [String] {
        var entries = entries(of: name, in: dictionary)
        if entries.isEmpty, let root = name.root { entries = names(typed: root, in: dictionary).flatMap { Self.entries(of: $0, in: dictionary) } }
        return unique(entries.flatMap { dictionary.senses(of: $0) })
    }

    /// The words with this dictionary form, one for each part of speech.
    static func names(typed text: String, in dictionary: WordDictionary) -> [WordName] {
        let names = dictionary.entries(word: text).map(name)
        guard names.isEmpty else { return uniqueNames(names) }
        let reflexive = WordName(lemma: text.lowercased(), kind: .verb, auxiliary: "essere")
        return entries(of: reflexive, in: dictionary).isEmpty ? [] : [reflexive]
    }

    static func data(for name: WordName, in dictionary: WordDictionary) -> DictionaryData {
        let entries = entries(of: name, in: dictionary)
        return DictionaryData(
            definitions: definitions(of: name, in: dictionary),
            forms: entries.lazy.map { ItalianFormLabels.labelled(dictionary.forms(of: $0), kind: $0.kind) }.first { !$0.isEmpty } ?? [],
            origin: entries.lazy.compactMap(\.etymology).first { !$0.isEmpty },
            hasEntry: !entries.isEmpty)
    }

    static func name(of entry: DictionaryEntry) -> WordName {
        WordName(lemma: entry.word, kind: entry.kind, gender: entry.gender,
                 auxiliary: entry.kind == .verb && entry.word.hasSuffix("rsi") ? "essere" : entry.auxiliary)
    }

    static func uniqueNames(_ names: [WordName]) -> [WordName] {
        var seen: Set<String> = []
        return names.filter { seen.insert($0.key).inserted }
    }

    static func unique(_ texts: [String]) -> [String] {
        var seen: Set<String> = []
        return texts.map(MarkdownText.oneLine).filter { !$0.isEmpty && seen.insert($0).inserted }
    }
}
