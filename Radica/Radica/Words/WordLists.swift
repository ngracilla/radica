import SwiftUI

/// What the vault screen shows for the words that need a meaning.
nonisolated enum WordsToDecide: Equatable {
    case lookingUp
    /// Some word files have not been read, so it is not known which words need a meaning; the text says why.
    case notKnown(String)
    case words([Word])

    static func of(_ deck: WordCards.Deck, isLoaded: Bool, knowsUndecided: Bool, files: WordFilesModel.State) -> WordsToDecide {
        switch files {
        case .loading: return .lookingUp
        case .downloading:
            return .notKnown("Some word files are still downloading from iCloud. Until they arrive, Radica cannot tell which words need a meaning.")
        case .unreadable(let name):
            return .notKnown("Could not read the file \(name) in the words folder, so Radica cannot tell which words need a meaning.")
        case .ready: return isLoaded && knowsUndecided ? .words(deck.toDecide) : .lookingUp
        }
    }
}

/// What the vault screen shows for the words with a chosen meaning.
nonisolated enum DecidedWords: Equatable {
    /// They are being looked up, or some word files have not been read; the first list says which.
    case notKnown
    /// In alphabetical order; empty when no word has a meaning yet.
    case words([Word])

    static func of(_ deck: WordCards.Deck, isLoaded: Bool, files: WordFilesModel.State) -> DecidedWords {
        let words = deck.decided.sorted { first, second in
            let order = first.lemma.compare(second.lemma, options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "it"))
            return order == .orderedSame ? first.id < second.id : order == .orderedAscending
        }
        return words.isEmpty && !(isLoaded && files == .ready) ? .notKnown : .words(words)
    }
}

/// The words that need a meaning. Not shown when there are none.
struct WordsToDecideSection: View {
    let open: (Word.ID) -> Void
    @Environment(CardsModel.self) private var cards
    @Environment(WordFilesModel.self) private var files

    var body: some View {
        switch WordsToDecide.of(cards.deck, isLoaded: cards.isLoaded, knowsUndecided: cards.knowsUndecided, files: files.state) {
        case .lookingUp:
            Section("Needs a meaning") { ProgressView() }
        case .notKnown(let reason):
            Section("Needs a meaning") { Text(reason).font(.footnote) }
        case .words(let words):
            if !words.isEmpty {
                Section("Needs a meaning (\(words.count))") {
                    ForEach(words) { word in WordRow(word: word) { open(word.id) } }
                }
            }
        }
    }
}

/// The words with a chosen meaning, the same ones that have cards.
struct DecidedWordsSection: View {
    let open: (Word.ID) -> Void
    @Environment(CardsModel.self) private var cards
    @Environment(WordFilesModel.self) private var files

    var body: some View {
        if case .words(let words) = DecidedWords.of(cards.deck, isLoaded: cards.isLoaded, files: files.state) {
            Section("Words (\(words.count))") {
                if words.isEmpty {
                    Text("No words with a meaning yet.").font(.footnote)
                }
                ForEach(words) { word in WordRow(word: word) { open(word.id) } }
            }
        }
    }
}

private struct WordRow: View {
    let word: Word
    let open: () -> Void

    var body: some View {
        Button(action: open) {
            HStack(alignment: .firstTextBaseline) {
                Text(word.lemma).foregroundStyle(Color.primary)
                Spacer()
                Text(word.partOfSpeechLabel).font(.footnote).foregroundStyle(Color.secondary)
            }
            .contentShape(Rectangle())
        }
    }
}

/// The word whose panel is open.
struct ShownWord: Identifiable {
    let id: Word.ID
}

extension View {
    /// Opens a word's panel. The word is the same as on its card and in the lists, so a choice shows in all of them.
    func wordPanel(_ shown: Binding<ShownWord?>, in cards: CardsModel) -> some View {
        sheet(item: shown) { shown in
            if let word = cards.word(shown.id) {
                WordDetailView(word: word)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
                    .presentationBackground(Color.cardBackground)
            }
        }
    }
}
