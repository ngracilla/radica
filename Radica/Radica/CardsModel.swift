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
                   hasWords: Bool, dictionaryMissing: Bool) -> CardsState {
        switch vault {
        case .none: return .noVault
        case .unavailable(let reason): return .vaultUnavailable(reason)
        case .open: break
        }
        if hasWords { return .cards }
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

/// The cards for the highlights in the sources. They change only when a whole lookup has finished.
@Observable
final class CardsModel {
    private(set) var words: [Word] = []
    private let data: WordDataModel

    init(data: WordDataModel = WordDataModel()) {
        self.data = data
    }

    var dictionaryMissing: Bool {
        if case .dictionaryNotInstalled = data.state { true } else { false }
    }

    func update(_ sources: [Source]) async {
        await data.load(sources.flatMap(\.highlights))
        guard !Task.isCancelled else { return }
        words = WordCards.build(sources, enrichments: data.results)
    }

    func clear() {
        words = []
    }
}
