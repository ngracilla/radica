import Foundation
import Testing
@testable import Radica

@MainActor
struct CardsStateTests {
    private let vault = VaultModel.State.open(URL(filePath: "/vault"))
    private let highlight = Highlight(text: "gatto", sentence: "==gatto==", paragraph: "", blockKind: .paragraph, blockID: nil, occurrence: 1)

    private func source(_ highlights: [Highlight] = [], state: Source.State = .ready) -> Source {
        Source(note: VaultNote(url: URL(filePath: "/vault/sources/Pagina.md"), path: "sources/Pagina.md"),
               highlights: highlights, state: state)
    }

    private func state(vault: VaultModel.State? = nil, sourcesState: SourcesModel.State = .ready, sources: [Source] = [],
                       hasWords: Bool = false, dictionaryMissing: Bool = false) -> CardsState {
        CardsState.of(vault: vault ?? self.vault, sourcesState: sourcesState, sources: sources,
                      hasWords: hasWords, dictionaryMissing: dictionaryMissing)
    }

    @Test func theVaultComesFirst() {
        #expect(state(vault: VaultModel.State.none, hasWords: true) == .noVault)
        #expect(state(vault: .unavailable("gone")) == .vaultUnavailable("gone"))
    }

    @Test func wordsAreShownWhenThereAreAny() {
        #expect(state(sources: [source(state: .downloading)], hasWords: true) == .cards)
    }

    @Test func eachReasonForNoCards() {
        #expect(state(sourcesState: .idle) == .lookingUp)
        #expect(state(sourcesState: .noSourcesFolder) == .noSourcesFolder)
        #expect(state(sources: [source([highlight])]) == .lookingUp)
        #expect(state(sources: [source([highlight])], dictionaryMissing: true) == .noDictionary)
        #expect(state(sources: [source(state: .downloading)]) == .downloading)
        #expect(state(sources: [source(state: .unreadable("no"))]) == .unreadable("Pagina"))
        #expect(state(sources: [source()]) == .noHighlights)
        #expect(state() == .noHighlights)
    }

    @Test func wordFilesThatAreNotReadExplainMissingCards() {
        func state(_ files: WordFilesModel.State, hasWords: Bool = false) -> CardsState {
            CardsState.of(vault: vault, sourcesState: .noSourcesFolder, sources: [], wordFiles: files, hasWords: hasWords, dictionaryMissing: false)
        }
        #expect(state(.loading) == .lookingUp)
        #expect(state(.downloading) == .downloading)
        #expect(state(.unreadable("gatto")) == .unreadable("gatto"))
        #expect(state(.ready) == .noSourcesFolder)
        #expect(state(.downloading, hasWords: true) == .cards)
    }

    @Test func theCardsFollowTheSources() async throws {
        let dictionary = try FixtureDictionary.make([.init(word: "gatto", kind: "noun", seenAs: [("gatto", "morphit")])])
        let model = CardsModel(dictionary: dictionary)
        await model.update([source([highlight])])
        #expect(model.words.count == 1)
        await model.update([source()])
        #expect(model.words.isEmpty)
    }
}
