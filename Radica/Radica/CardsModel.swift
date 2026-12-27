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

    @MainActor
    static func of(vault: VaultModel.State, sourcesState: SourcesModel.State, sources: [Source],
                   wordFiles: WordFilesModel.State = .ready, hasWords: Bool, dictionaryMissing: Bool) -> CardsState {
        switch vault {
        case .none: return .noVault
        case .unavailable(let reason): return .vaultUnavailable(reason)
        case .open: break
        }
        if hasWords { return .cards }
        // Saved words have cards too, so it is not known yet that there are none.
        switch wordFiles {
        case .loading: return .lookingUp
        case .downloading: return .downloading
        case .unreadable(let name): return .unreadable(name)
        case .ready: break
        }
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

/// The cards for the word files and the highlights in the sources. They change only when a whole lookup has finished.
@Observable
final class CardsModel {
    private(set) var deck = WordCards.Deck()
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

    var words: [Word] { deck.words }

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
    }

    func clear() {
        deck = WordCards.Deck()
    }
}
