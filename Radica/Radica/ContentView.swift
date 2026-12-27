//
//  ContentView.swift
//  Radica
//
//  Created by Nick Gracilla on 2026-12-20.
//

import SwiftUI

/// What the cards are built from; they are looked up again when it changes.
private struct CardsLookupRequest: Equatable {
    let sources: [Source]
    let sourcesState: SourcesModel.State
    let files: [WordFile]
    let filesState: WordFilesModel.State
    let hasRequestedLanguageData: Bool
}

/// The word cards, one per screen, swiped left and right.
struct ContentView: View {
    @State private var position = ScrollPosition(idType: Word.ID.self)
    private let requestedID: String?
    private let opensDetailOnLaunch: Bool
    private let initialTab: WordDetailTab
    private let showsSamples: Bool
    private let vaultPath: String?
    @State private var vault = VaultModel()
    @State private var sources = SourcesModel()
    @State private var cards = CardsModel()
    @State private var wordFiles = WordFilesModel()
    @State private var showsVault: Bool
    @State private var hasOpenedVault = false
    @State private var scannedVault: URL?
    /// Raised to ask for another scan of the sources.
    @State private var refreshCount = 0
    @Environment(\.scenePhase) private var scenePhase
    @State private var hasRequestedLanguageData = false

    init() {
        #if DEBUG
        // Launch arguments for screenshots, since simctl cannot swipe or use the folder picker:
        // `-startWord <lemma>`, `-openDetail YES`, `-tab <name>`, `-openVault YES`,
        // `-samples YES` and `-vaultPath <folder>`.
        let arguments = UserDefaults.standard
        requestedID = arguments.string(forKey: "startWord")
        opensDetailOnLaunch = arguments.bool(forKey: "openDetail")
        initialTab = WordDetailTab(rawValue: arguments.string(forKey: "tab") ?? "") ?? .meanings
        showsSamples = arguments.bool(forKey: "samples")
        vaultPath = arguments.string(forKey: "vaultPath")
        _showsVault = State(initialValue: arguments.bool(forKey: "openVault"))
        #else
        requestedID = nil
        opensDetailOnLaunch = false
        initialTab = .meanings
        showsSamples = false
        vaultPath = nil
        _showsVault = State(initialValue: false)
        #endif
    }

    /// The requested word, by id or lemma, if there is one; otherwise the first.
    nonisolated static func startID(requested: String?, in words: [Word]) -> Word.ID? {
        words.first { $0.id == requested || $0.lemma == requested }?.id ?? words.first?.id
    }

    private var words: [Word] { showsSamples ? Word.samples : cards.deck.decided }

    private var state: CardsState {
        if showsSamples { return .cards }
        guard hasOpenedVault else { return .lookingUp }
        return CardsState.of(vault: vault.state, sourcesState: sources.state, sources: sources.sources,
                             wordFiles: wordFiles.state, hasCards: !cards.deck.decided.isEmpty,
                             toDecide: cards.deck.toDecide.count, dictionaryMissing: cards.dictionaryMissing)
    }

    private struct ScanRequest: Equatable {
        let vault: URL?
        let count: Int
    }

    var body: some View {
        Group {
            if state == .cards {
                cardList
            } else {
                emptyScreen
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.cardBackground.ignoresSafeArea())
        .overlay(alignment: .topTrailing) {
            Button { showsVault = true } label: {
                Image(systemName: "folder")
                    .font(.title3)
                    .padding(12)
            }
            .accessibilityLabel("Vault")
        }
        .sheet(isPresented: $showsVault) { VaultSheet(model: vault, sources: sources) }
        .environment(\.vaultName, vault.vaultURL?.lastPathComponent)
        .environment(cards)
        .environment(wordFiles)
        .task { openVault() }
        .task(id: ScanRequest(vault: vault.vaultURL, count: refreshCount)) { await scan() }
        // Words are looked up again once Apple's language data has arrived.
        .task {
            await AppleLanguageTools.requestLanguageData()
            hasRequestedLanguageData = true
        }
        .task(id: CardsLookupRequest(sources: sources.sources, sourcesState: sources.state, files: wordFiles.files,
                                     filesState: wordFiles.state, hasRequestedLanguageData: hasRequestedLanguageData)) {
            // Cards from only one of the two would soon change places.
            guard sources.state != .idle, wordFiles.state != .loading else { return }
            await cards.update(sources.sources, files: wordFiles.files, marksUndecided: wordFiles.state == .ready,
                               hasLanguageData: hasRequestedLanguageData)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { refreshCount += 1 }
        }
        // Changes made in the vault since the last scan are picked up when the vault screen opens and closes.
        .onChange(of: showsVault) { refreshCount += 1 }
        .preferredColorScheme(.dark)
    }

    private var cardList: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 0) {
                ForEach(words) { word in
                    WordCardView(
                        word: word,
                        opensDetailOnLaunch: opensDetailOnLaunch && word.id == Self.startID(requested: requestedID, in: words),
                        initialTab: initialTab
                    )
                        .containerRelativeFrame([.horizontal, .vertical])
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.viewAligned(limitBehavior: .alwaysByOne))
        .scrollPosition($position)
        // An initial position is ignored before the cards have a size.
        .task {
            if showChosenWord() { return }
            if let id = Self.startID(requested: requestedID, in: words) { position.scrollTo(id: id) }
        }
        // Keep the card in view when others are added or removed around it.
        .onChange(of: words.map(\.id)) {
            if showChosenWord() { return }
            if let id = position.viewID(type: Word.ID.self) { position.scrollTo(id: id) }
        }
        .onChange(of: wordFiles.wordToShow) { showChosenWord() }
        .scrollIndicators(.hidden)
    }

    /// Brings the card of a word that a sentence was moved to into view, once it is there.
    @discardableResult
    private func showChosenWord() -> Bool {
        guard let id = wordFiles.wordToShow, words.contains(where: { $0.id == id }) else { return false }
        position.scrollTo(id: id)
        wordFiles.wordToShow = nil
        return true
    }

    private var emptyScreen: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if state == .lookingUp {
                    ProgressView()
                }
                Text(Self.message(for: state))
                    .font(.title3)
                    .fixedSize(horizontal: false, vertical: true)
                switch state {
                case .noVault, .vaultUnavailable:
                    Button("Choose vault folder") { showsVault = true }
                        .buttonStyle(.bordered)
                case .wordsToDecide:
                    Button("Show the words") { showsVault = true }
                        .buttonStyle(.bordered)
                default:
                    EmptyView()
                }
            }
            .foregroundStyle(Color.cardText)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 24)
            .padding(.vertical, 96)
        }
    }

    nonisolated static func message(for state: CardsState) -> String {
        switch state {
        case .cards: ""
        case .noVault: "Choose your Obsidian vault to see your words."
        case .vaultUnavailable(let reason): reason
        case .noSourcesFolder: "No sources yet. Clip a page with the Web Clipper into a folder named sources at the top of the vault."
        case .lookingUp: "Looking up your words…"
        case .downloading: "Your notes are still downloading from iCloud."
        case .unreadable(let name): "Could not read the note \(name)."
        case .noDictionary: "The dictionary is not installed, so there are no words to show."
        case .noHighlights: "No words yet. Highlight a word in a page saved to sources, and you can choose its meaning."
        case .wordsToDecide(let count):
            "\(count == 1 ? "1 word needs" : "\(count) words need") a meaning. A word has a card here once you have chosen its meaning."
        }
    }

    private func openVault() {
        guard !hasOpenedVault else { return }
        if let vaultPath {
            vault.choose(URL(filePath: vaultPath, directoryHint: .isDirectory))
        } else {
            vault.reopen()
        }
        hasOpenedVault = true
    }

    private func scan() async {
        let url = vault.vaultURL
        if url != scannedVault {
            scannedVault = url
            sources.forget()
            wordFiles.forget()
            cards.clear()
        }
        guard let url else { return }
        async let words: Void = wordFiles.refresh(vault: url)
        await sources.refresh(vault: url)
        await words
    }
}

extension EnvironmentValues {
    /// The vault's folder name, which the address that opens a note in Obsidian needs.
    @Entry var vaultName: String?
}

#Preview {
    ContentView()
}
