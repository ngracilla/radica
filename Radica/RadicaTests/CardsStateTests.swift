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
                       hasCards: Bool = false, toDecide: Int = 0, dictionaryMissing: Bool = false) -> CardsState {
        CardsState.of(vault: vault ?? self.vault, sourcesState: sourcesState, sources: sources,
                      hasCards: hasCards, toDecide: toDecide, dictionaryMissing: dictionaryMissing)
    }

    @Test func theVaultComesFirst() {
        #expect(state(vault: VaultModel.State.none, hasCards: true) == .noVault)
        #expect(state(vault: .unavailable("gone")) == .vaultUnavailable("gone"))
    }

    @Test func wordsAreShownWhenThereAreAny() {
        #expect(state(sources: [source(state: .downloading)], hasCards: true) == .cards)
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

    @Test func wordsToDecideExplainMissingCards() {
        #expect(state(sources: [source([highlight]), source(state: .downloading)], toDecide: 2) == .wordsToDecide(2))
        #expect(state(sources: [source([highlight])], hasCards: true, toDecide: 2) == .cards)
        #expect(ContentView.message(for: .wordsToDecide(1)).hasPrefix("1 word needs a meaning."))
        #expect(ContentView.message(for: .wordsToDecide(2)).hasPrefix("2 words need a meaning."))
    }

    @Test func wordFilesThatAreNotReadExplainMissingCards() {
        func state(_ files: WordFilesModel.State, hasCards: Bool = false, toDecide: Int = 0) -> CardsState {
            CardsState.of(vault: vault, sourcesState: .noSourcesFolder, sources: [], wordFiles: files,
                          hasCards: hasCards, toDecide: toDecide, dictionaryMissing: false)
        }
        #expect(state(.loading) == .lookingUp)
        #expect(state(.downloading) == .downloading)
        #expect(state(.unreadable("gatto")) == .unreadable("gatto"))
        #expect(state(.ready) == .noSourcesFolder)
        #expect(state(.downloading, hasCards: true) == .cards)
        // Which words need a meaning is known only once every file has been read.
        #expect(state(.downloading, toDecide: 2) == .downloading)
    }

    @Test func theCardsFollowTheSources() async throws {
        let dictionary = try FixtureDictionary.make([.init(word: "gatto", kind: "noun", seenAs: [("gatto", "morphit")])])
        let model = CardsModel(dictionary: dictionary)
        await model.update([source([highlight])])
        #expect(model.words.count == 1)
        #expect(model.isLoaded && model.knowsUndecided)
        await model.update([source()])
        #expect(model.words.isEmpty)
        #expect(model.isLoaded)
        await model.update([source([highlight])], marksUndecided: false)
        #expect(model.isLoaded && !model.knowsUndecided)
        // The vault was forgotten.
        model.clear()
        #expect(model.deck == WordCards.Deck())
        #expect(!model.isLoaded && !model.knowsUndecided)
    }
}
