import Foundation
import Observation

/// What the main screen shows: the cards, or why there are none.
nonisolated enum CardsState: Equatable {
    case cards
    case noVault
    case vaultUnavailable(String)
    case noSourcesFolder
    case lookingUp
    case downloading
    /// The name of a note that could not be read.
    case unreadable(String)
    case noDictionary
    case noHighlights
    /// No word has a chosen meaning, and this many need one.
    case wordsToDecide(Int)

    @MainActor
    static func of(vault: VaultModel.State, sourcesState: SourcesModel.State, sources: [Source],
                   wordFiles: WordFilesModel.State = .ready, hasCards: Bool, toDecide: Int = 0, dictionaryMissing: Bool) -> CardsState {
        switch vault {
        case .none: return .noVault
        case .unavailable(let reason): return .vaultUnavailable(reason)
        case .open: break
        }
        if hasCards { return .cards }
        // Saved words have cards too, so it is not known yet that there are none.
        switch wordFiles {
        case .loading: return .lookingUp
        case .downloading: return .downloading
        case .unreadable(let name): return .unreadable(name)
        case .ready: break
        }
        if toDecide > 0 { return .wordsToDecide(toDecide) }
        switch sourcesState {
        case .idle: return .lookingUp
        case .noSourcesFolder: return .noSourcesFolder
        case .ready: break
        }
        if sources.contains(where: { !$0.highlights.isEmpty }) {
            return dictionaryMissing ? .noDictionary : .lookingUp
        }
        if sources.contains(where: { $0.state == .downloading }) { return .downloading }
        for source in sources {
            if case .unreadable = source.state {
                return .unreadable(source.note.url.deletingPathExtension().lastPathComponent)
            }
        }
        return .noHighlights
    }
}

/// The words for the word files and the highlights in the sources. They change only when a whole lookup has finished.
@Observable
final class CardsModel {
    private(set) var deck = WordCards.Deck()
    /// Whether a lookup has finished for the open vault.
    private(set) var isLoaded = false
    /// Whether the deck was built with every word file read, so that it says which words need a meaning.
    private(set) var knowsUndecided = false
    private let data: WordDataModel
    private let dictionary: WordDictionary?
    /// What the lookup results are for, so that a saved choice does not look every highlight up again.
    private var lookedUp: Lookup?

    private struct Lookup: Equatable {
        let highlights: [Highlight]
        let hasLanguageData: Bool
    }

    init(dictionary: WordDictionary? = WordDictionary.bundled) {
        self.dictionary = dictionary
        data = WordDataModel(dictionary: dictionary)
    }

    /// Every word, with a card or not.
    var words: [Word] { deck.words }

    /// A word in the deck, whichever list it is in, so that an open panel keeps its word when a choice is saved.
    func word(_ id: Word.ID) -> Word? { deck.words.first { $0.id == id } }

    var dictionaryMissing: Bool { dictionary == nil }

    func enrichment(for highlight: Highlight) -> Enrichment? { data.enrichment(for: highlight) }

    /// The card a highlight is on, and the meaning chosen for it.
    func place(of highlight: Highlight, in source: Source) -> WordCards.Place? {
        deck.places[HighlightPlace(notePath: source.note.path, highlight: highlight)]
    }

    /// `marksUndecided` is false while some word files have not been read.
    func update(_ sources: [Source], files: [WordFile] = [], marksUndecided: Bool = true, hasLanguageData: Bool = false) async {
        let lookup = Lookup(highlights: sources.flatMap(\.highlights), hasLanguageData: hasLanguageData)
        if lookup != lookedUp {
            await data.load(lookup.highlights)
            guard !Task.isCancelled else { return }
            lookedUp = lookup
        }
        let (enrichments, dictionary) = (data.results, dictionary)
        let deck = await Task.detached(priority: .userInitiated) {
            var known: [String: DictionaryData] = [:]
            if let dictionary {
                for file in files { known[file.name.key] = DictionaryWords.data(for: file.name, in: dictionary) }
            }
            return WordCards.deck(sources, enrichments: enrichments, files: files, dictionary: known, marksUndecided: marksUndecided)
        }.value
        guard !Task.isCancelled else { return }
        self.deck = deck
        isLoaded = true
        knowsUndecided = marksUndecided
    }

    func clear() {
        deck = WordCards.Deck()
        isLoaded = false
        knowsUndecided = false
    }
}
