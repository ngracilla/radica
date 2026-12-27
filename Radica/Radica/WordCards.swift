import Foundation

/// Builds the cards from the word files and the highlights in the sources.
nonisolated enum WordCards {
    /// Where a highlight is on the cards.
    struct Place: Hashable, Sendable {
        let wordID: Word.ID
        /// The meaning chosen for it; nil while there is none.
        let definition: String?
    }

    struct Deck: Hashable, Sendable {
        var words: [Word] = []
        var places: [HighlightPlace: Place] = [:]

        /// The words with a chosen meaning: those that have a card. One with another sentence to decide is in both lists.
        var decided: [Word] { words.filter { !$0.meanings.isEmpty } }
        /// The words with a sentence that needs a meaning, from the most recently changed sources first.
        var toDecide: [Word] { words.filter(\.needsDecision) }
    }

    static func build(_ sources: [Source], enrichments: [Highlight: Enrichment]) -> [Word] {
        deck(sources, enrichments: enrichments).words
    }

    /// Every word, with a card or not: one for each file with a meaning and each dictionary word highlighted, from the most recently changed
    /// sources first; words that are no longer highlighted come last, the most recently changed file first.
    /// A highlight with a chosen meaning is on the card of the word it was saved under.
    /// One without a meaning or a result in `enrichments` is left out.
    /// `marksUndecided` is false while it is not known which highlights have a meaning.
    static func deck(_ sources: [Source], enrichments: [Highlight: Enrichment], files: [WordFile] = [],
                     dictionary: [String: DictionaryData] = [:], marksUndecided: Bool = true) -> Deck {
        let newestFirst = sources.sorted { first, second in
            let (a, b) = (first.modified ?? .distantPast, second.modified ?? .distantPast)
            if a != b { return a > b }
            return first.note.path.localizedStandardCompare(second.note.path) == .orderedAscending
        }
        let filesByKey = Dictionary(grouping: files.filter { !$0.meanings.isEmpty }, by: \.name.key)
        // A file whose sentences were all moved away still says which word its own comes from.
        let rooted = Dictionary(files.filter { $0.meanings.isEmpty && $0.name.root != nil }.map { ($0.name.key, $0.name) }) { first, _ in first }
        let matches = WordMatching.matches(files, in: sources)

        var deck = Deck()
        var order: [String] = []
        var data: [String: Enrichment] = [:]
        var examples: [String: [WordExample]] = [:]
        // Where each saved sentence is now; nil inside when its place has no block id.
        var blocks: [SavedSentence: String?] = [:]
        func add(_ id: String) { if !order.contains(id) { order.append(id) } }

        for source in newestFirst {
            for highlight in source.highlights {
                let place = HighlightPlace(notePath: source.note.path, highlight: highlight)
                let enrichment = enrichments[highlight]
                let id = enrichment.map(id(of:))
                if let id, data[id] == nil { data[id] = enrichment }
                if let found = matches[place], let first = found.first {
                    for match in found {
                        add(match.key)
                        blocks.updateValue(highlight.blockID, forKey: match.sentence)
                    }
                    deck.places[place] = Place(wordID: first.key, definition: first.definition)
                    continue
                }
                guard let id else { continue }
                add(id)
                deck.places[place] = Place(wordID: id, definition: nil)
                let example = WordMatching.example(of: highlight, in: source)
                // Only a sentence from the same note and block is a repeat, so every source stays reachable.
                if examples[id]?.contains(where: {
                    $0.sentence == example.sentence && $0.emphasizedText == example.emphasizedText
                        && $0.emphasizedOffset == example.emphasizedOffset
                        && $0.notePath == example.notePath && $0.blockID == example.blockID
                }) != true { examples[id, default: []].append(example) }
            }
        }
        func changed(_ key: String) -> Date { filesByKey[key]?.compactMap(\.modified).max() ?? .distantPast }
        order += filesByKey.keys.filter { !order.contains($0) }.sorted {
            changed($0) != changed($1) ? changed($0) > changed($1) : $0.localizedStandardCompare($1) == .orderedAscending
        }

        deck.words = order.compactMap { id in
            var word: Word
            if let files = filesByKey[id], let name = files.first?.name {
                word = Self.word(id: id, name: name, enrichment: data[id], dictionary: dictionary[id])
                word.name = name
                word.meanings = meanings(of: files, sources: sources, blocks: blocks)
                word.examples = examples[id] ?? []
            } else if let enrichment = data[id], let name = rooted[id] {
                word = Self.word(id: id, name: name, enrichment: enrichment, dictionary: dictionary[id])
                word.name = name
                word.examples = examples[id] ?? []
            } else if let enrichment = data[id] {
                word = enrichment.word(id: id, examples: examples[id] ?? [])
            } else {
                return nil
            }
            word.needsDecision = marksUndecided && !word.examples.isEmpty
            return word
        }
        return deck
    }

    /// The same dictionary word and part of speech; without a dictionary entry, the same text.
    static func id(of enrichment: Enrichment) -> String {
        WordName.key(lemma: enrichment.lemma, kind: enrichment.kind)
    }

    /// The word as its file names it, with what the dictionary has for it.
    private static func word(id: String, name: WordName, enrichment: Enrichment?, dictionary: DictionaryData?) -> Word {
        let definitions = dictionary?.definitions
            ?? enrichment.map { ($0.definition.map { [$0] } ?? []) + $0.otherSenses } ?? []
        let isListed = dictionary?.hasEntry ?? (enrichment?.status == .found)
        return Word(id: id, status: isListed ? .found : name.kind == .phrase ? .unconfirmed : .notFound,
                    lemma: name.lemma, partOfSpeech: PartOfSpeech(name.kind), genders: Gender.list(name.gender),
                    auxiliary: name.auxiliary, definition: definitions.first, otherSenses: Array(definitions.dropFirst()),
                    forms: enrichment?.forms ?? dictionary?.forms ?? [], origin: enrichment?.origin ?? dictionary?.origin)
    }

    private static func meanings(of files: [WordFile], sources: [Source], blocks: [SavedSentence: String?]) -> [WordMeaning] {
        var result: [WordMeaning] = []
        for file in files {
            for meaning in file.meanings {
                let sentences = meaning.sentences.map { saved in
                    // Without a source in the vault there is no way back: Obsidian would make a new, empty note.
                    let path = sources.first { saved.links(to: $0.note.path) }?.note.path
                        ?? file.linkedPaths[saved.target]
                    return WordExample(saved, notePath: path, blockID: blocks[saved, default: saved.blockID])
                }
                if let index = result.firstIndex(where: { $0.definition == meaning.definition }) {
                    result[index].sentences += sentences
                } else {
                    result.append(WordMeaning(definition: meaning.definition, sentences: sentences))
                }
            }
        }
        return result
    }
}
