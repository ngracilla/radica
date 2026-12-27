import Foundation

/// The meanings offered for a sentence, by word.
nonisolated struct MeaningOptions: Hashable, Sendable {
    struct Group: Hashable, Sendable, Identifiable {
        let name: WordName
        let definitions: [String]
        var id: String { name.key }
    }

    /// The word the sentence is on now: the meanings already chosen for it, then the dictionary's.
    var current: Group
    /// Other words the written form could lead to.
    var others: [Group] = []

    /// `chosen` holds the definitions already in each word's file, by the word's key.
    static func make(for example: WordExample, of name: WordName, chosen: [String: [String]],
                     tools: some LanguageTools, in dictionary: WordDictionary?) -> MeaningOptions {
        func group(_ name: WordName) -> Group {
            let known = dictionary.map { DictionaryWords.definitions(of: name, in: $0) } ?? []
            return Group(name: name, definitions: DictionaryWords.unique((chosen[name.key] ?? []) + known))
        }
        var result = MeaningOptions(current: group(name))
        guard let dictionary else { return result }

        // Looked up again from the sentence itself, because its highlight may be gone or on another word's card.
        let lookup = Enricher.enrich(highlight(for: example), tools: tools, in: dictionary)
        var names = lookup.status == .found ? [lookup.name] : []
        names += lookup.candidates.map(DictionaryWords.name)
        names += dictionary.entries(form: example.emphasizedText).map { DictionaryWords.name(of: $0.entry) }
        result.others = DictionaryWords.uniqueNames([name] + names).dropFirst().map(group).filter { !$0.definitions.isEmpty }
        return result
    }

    /// The words for a dictionary form the user typed. When the dictionary has none, one word without definitions.
    static func typed(_ text: String, chosen: [String: [String]], in dictionary: WordDictionary?) -> [Group] {
        let text = MarkdownText.oneLine(text)
        guard !text.isEmpty else { return [] }
        var names = (dictionary?.entries(word: text) ?? []).map(DictionaryWords.name)
        if names.isEmpty, let dictionary {
            let reflexive = WordName(lemma: text.lowercased(), kind: .verb, auxiliary: "essere")
            if !DictionaryWords.entries(of: reflexive, in: dictionary).isEmpty { names = [reflexive] }
        }
        if names.isEmpty { names = [WordName(lemma: text, kind: text.contains(" ") ? .phrase : nil)] }
        return DictionaryWords.uniqueNames(names).map { name in
            let known = dictionary.map { DictionaryWords.definitions(of: name, in: $0) } ?? []
            return Group(name: name, definitions: DictionaryWords.unique((chosen[name.key] ?? []) + known))
        }
    }

    private static func highlight(for example: WordExample) -> Highlight {
        var sentence = example.sentence
        if let range = example.emphasizedRange { sentence.replaceSubrange(range, with: "==\(sentence[range])==") }
        return Highlight(text: example.emphasizedText, sentence: sentence, paragraph: sentence, blockKind: .paragraph,
                         blockID: example.blockID, occurrence: 1)
    }
}
