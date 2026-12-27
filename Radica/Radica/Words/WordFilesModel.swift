import Foundation
import Observation

/// The word files in the vault, and the user's choices saved in them. The files are the only place a choice is kept.
@Observable
final class WordFilesModel {
    nonisolated enum State: Equatable {
        case loading
        /// Some files are in iCloud and not on the device yet.
        case downloading
        case unreadable(String)
        case ready
    }

    enum Outcome: Equatable {
        case saved
        /// Saved under another word, whose card has this id.
        case savedUnderAnotherWord(Word.ID)
        case failed(String)
    }

    private(set) var state = State.loading
    private(set) var files: [WordFile] = []
    /// The card to bring into view once the cards have it.
    var wordToShow: Word.ID?

    private let icloud: ICloudFiles
    private let access: WordFileStore.Access
    private let dictionary: WordDictionary?
    private let retryDelay: Duration
    private let maximumRetries: Int
    private var vault: URL?
    private var latestScan = 0

    init(icloud: ICloudFiles = SystemICloudFiles(), access: WordFileStore.Access = .init(),
         dictionary: WordDictionary? = WordDictionary.bundled, retryDelay: Duration = .seconds(2), maximumRetries: Int = 10) {
        self.icloud = icloud
        self.access = access
        self.dictionary = dictionary
        self.retryDelay = retryDelay
        self.maximumRetries = maximumRetries
    }

    /// Reads the word files. Those not on the device are requested and checked again shortly after.
    func refresh(vault: URL) async {
        self.vault = vault
        latestScan += 1
        let scan = latestScan
        await read(vault, number: scan)
        var retries = 0
        while state == .downloading, retries < maximumRetries, !Task.isCancelled, scan == latestScan {
            retries += 1
            try? await Task.sleep(for: retryDelay)
            guard scan == latestScan, !Task.isCancelled else { return }
            await read(vault, number: scan)
        }
    }

    func forget() {
        vault = nil
        latestScan += 1
        state = .loading
        files = []
        wordToShow = nil
    }

    /// Why a meaning cannot be chosen now; nil when it can. Files that were missing are looked for again.
    func checkReady() async -> String? {
        guard let vault else { return "Nessun vault aperto." }
        // A file that has not arrived could be this word's, and a second one would be made.
        if state != .ready || WordFileStore.notes(in: vault).contains(where: { !icloud.isDownloaded($0.url) }) {
            latestScan += 1
            await read(vault, number: latestScan)
        }
        return reasonNotReady
    }

    private var reasonNotReady: String? {
        switch state {
        case .ready: nil
        case .loading: "Sto ancora leggendo i file delle parole."
        case .downloading: "I file delle parole si stanno ancora scaricando da iCloud."
        case .unreadable(let name): "Non è possibile leggere il file «\(name)» nella cartella words."
        }
    }

    /// The meanings to offer for a sentence of the word `name`.
    func options(for example: WordExample, of name: WordName) async -> MeaningOptions {
        let (chosen, dictionary) = (chosenDefinitions, dictionary)
        return await Task.detached {
            MeaningOptions.make(for: example, of: name, chosen: chosen, tools: AppleLanguageTools(), in: dictionary)
        }.value
    }

    /// The words, with their meanings, for a dictionary form the user typed.
    func options(typed text: String) async -> [MeaningOptions.Group] {
        let (chosen, dictionary) = (chosenDefinitions, dictionary)
        return await Task.detached { MeaningOptions.typed(text, chosen: chosen, in: dictionary) }.value
    }

    private var chosenDefinitions: [String: [String]] {
        Dictionary(files.map { ($0.name.key, $0.meanings.map(\.definition)) }, uniquingKeysWith: +)
    }

    /// Saves `definition` as the meaning of one of `word`'s sentences, under the word `name`.
    /// `root` is the word the definition was taken from, when that is another one.
    func choose(_ definition: String, for example: WordExample, of word: Word, as name: WordName, root: String? = nil) async -> Outcome {
        if let reason = await checkReady() { return .failed(reason) }
        guard let vault else { return .failed("Nessun vault aperto.") }
        guard !MarkdownText.oneLine(definition).isEmpty else { return .failed("Scrivi un significato.") }
        guard let sentence = example.saved ?? SavedSentence(example) else {
            return .failed("Non salvato: il nome della fonte contiene caratteri che un link non può avere.")
        }

        let current = files.first { $0.name.key == word.id }?.name
        let (access, dictionary) = (access, dictionary)
        let isSaved = example.saved != nil
        let from = isSaved ? word.id : nil
        let error = await Task.detached { () -> WordFileError? in
            let known = current.flatMap { name in dictionary.map { DictionaryWords.definitions(of: name, in: $0) } } ?? []
            do {
                try WordFileStore.save(WordChoice(sentence: sentence, definition: definition, name: name, root: root, from: from,
                                                  fromDefinitions: known), in: vault, access: access)
                return nil
            } catch {
                return error as? WordFileError ?? .notSaved
            }
        }.value

        // Whatever happened, the screen shows what the files hold.
        if self.vault == vault {
            latestScan += 1
            await read(vault, number: latestScan)
        }
        switch error {
        case nil:
            guard name.key != word.id else { return .saved }
            wordToShow = name.key
            return .savedUnderAnotherWord(name.key)
        case .unreadable(let name): return .failed("Non salvato: non è possibile leggere il file «\(name)».")
        case .notSaved: return .failed("Non è stato possibile salvare. Riprova.")
        case .notRemovedFromOldWord:
            return .failed("Salvato con la parola nuova, ma la frase è rimasta anche con quella vecchia.")
        }
    }

    private func read(_ vault: URL, number: Int) async {
        let notes = await Task.detached { WordFileStore.notes(in: vault) }.value
        guard number == latestScan else { return }
        let missing = notes.filter { !icloud.isDownloaded($0.url) }
        for note in missing { try? icloud.requestDownload(of: note.url) }
        let present = notes.filter { !missing.contains($0) }
        let access = access
        let result = await Task.detached { WordFileStore.read(present, in: vault, access: access) }.value
        guard number == latestScan else { return }
        files = result.files
        state = !missing.isEmpty ? .downloading : result.unreadable.first.map(State.unreadable) ?? .ready
    }
}
