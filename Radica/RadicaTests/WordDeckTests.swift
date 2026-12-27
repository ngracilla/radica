import Foundation
import Testing
@testable import Radica

/// The cards built from word files and highlights.
struct WordDeckTests {
    private let cat = WordName(lemma: "gatto", kind: .noun, gender: "masculine")
    private let highlight = WordFixture.highlight("gatto", "Il ==gatto== dorme.", block: "p1")
    private let second = WordFixture.highlight("gatti", "Due ==gatti== qui.", block: "p2")
    private let saved = WordFixture.sentence("Il gatto dorme.", "gatto", block: "p1")

    private func enrichment(_ highlight: Highlight, _ lemma: String = "gatto", _ kind: EntryKind? = .noun,
                            _ status: EnrichmentStatus = .found) -> Enrichment {
        Enrichment(status: status, lemma: lemma, kind: kind, gender: nil, auxiliary: nil,
                   definition: status == .found ? "Uno." : nil, otherSenses: status == .found ? ["Due."] : [], forms: [], origin: "origine",
                   candidates: [], formSeen: highlight.text, example: WordExample(highlight), sources: [:])
    }

    private func deck(_ highlights: [Highlight], _ files: [WordFile], marksUndecided: Bool = true) -> WordCards.Deck {
        WordCards.deck([WordFixture.source(highlights)],
                       enrichments: Dictionary(uniqueKeysWithValues: highlights.map { ($0, enrichment($0)) }),
                       files: files, marksUndecided: marksUndecided)
    }

    @Test func aWordIsMarkedWhileASentenceHasNoMeaning() throws {
        let file = WordFixture.file(cat, [("Uno.", [saved])])
        #expect(deck([highlight, second], []).words.map(\.needsDecision) == [true])
        let some = try #require(deck([highlight, second], [file]).words.first)
        #expect(some.needsDecision)
        #expect(some.meanings.map(\.definition) == ["Uno."])
        #expect(some.meanings.first?.sentences.map(\.sentence) == ["Il gatto dorme."])
        #expect(some.examples.map(\.sentence) == ["Due gatti qui."])
        #expect(some.unchosenDefinitions == ["Due."])
        let all = deck([highlight], [file]).words
        #expect(all.map(\.needsDecision) == [false])
        #expect(all.map(\.id) == deck([highlight], []).words.map(\.id))
    }

    @Test func onlyWordsWithAMeaningHaveACard() {
        let file = WordFixture.file(cat, [("Uno.", [saved])])
        func lists(_ deck: WordCards.Deck) -> [[String]] { [deck.toDecide.map(\.lemma), deck.decided.map(\.lemma)] }
        #expect(lists(deck([highlight, second], [])) == [["gatto"], []])
        #expect(lists(deck([highlight, second], [file])) == [["gatto"], ["gatto"]])
        #expect(lists(deck([highlight], [file])) == [[], ["gatto"]])
        // Saved and no longer highlighted.
        #expect(lists(deck([], [file])) == [[], ["gatto"]])
        // Some word files have not been read.
        #expect(lists(deck([highlight, second], [file], marksUndecided: false)) == [[], ["gatto"]])
    }

    @Test func theFirstListSaysWhenItIsNotKnownWhatNeedsAMeaning() {
        let deck = deck([highlight], [])
        func list(isLoaded: Bool = true, knows: Bool = true, _ files: WordFilesModel.State = .ready) -> WordsToDecide {
            WordsToDecide.of(deck, isLoaded: isLoaded, knowsUndecided: knows, files: files)
        }
        #expect(list() == .words(deck.toDecide))
        #expect(list(isLoaded: false, knows: false) == .lookingUp)
        #expect(list(.loading) == .lookingUp)
        // The files have arrived, and the deck was built before that.
        #expect(list(knows: false) == .lookingUp)
        guard case .notKnown(let downloading) = list(knows: false, .downloading) else { Issue.record("expected a reason"); return }
        #expect(downloading.contains("downloading"))
        guard case .notKnown(let unreadable) = list(knows: false, .unreadable("gatto")) else { Issue.record("expected a reason"); return }
        #expect(unreadable.contains("gatto"))
    }

    @Test func decidedWordsAreListedAlphabetically() {
        let files = [("zio", EntryKind.noun), ("è", .verb), ("Etna", .noun), ("dare", .verb), ("dare", .noun)].map { lemma, kind in
            WordFixture.file(WordName(lemma: lemma, kind: kind), [("Uno.", [WordFixture.sentence("Un \(lemma).", lemma)])])
        }
        let deck = WordCards.deck([], enrichments: [:], files: files)
        guard case .words(let words) = DecidedWords.of(deck, isLoaded: true, files: .downloading) else { Issue.record("expected words"); return }
        #expect(words.map(\.id) == ["noun:dare", "verb:dare", "verb:è", "noun:etna", "noun:zio"])
    }

    @Test func thereAreNoDecidedWordsOnlyOnceEverythingIsRead() {
        let none = deck([highlight], [])
        #expect(DecidedWords.of(none, isLoaded: true, files: .ready) == .words([]))
        #expect(DecidedWords.of(none, isLoaded: false, files: .ready) == .notKnown)
        #expect(DecidedWords.of(none, isLoaded: true, files: .downloading) == .notKnown)
    }

    @Test func aPhraseTheDictionaryDoesNotHaveCanBeDecided() {
        let phrase = WordFixture.highlight("fare il gatto", "Vuole ==fare il gatto==.")
        let source = WordFixture.source([phrase])
        let found = [phrase: enrichment(phrase, "fare il gatto", .phrase, .unconfirmed)]
        #expect(WordCards.deck([source], enrichments: found).toDecide.map(\.lemma) == ["fare il gatto"])
        let file = WordFixture.file(WordName(lemma: "fare il gatto", kind: .phrase),
                                    [("Mio.", [WordFixture.sentence("Vuole fare il gatto.", "fare il gatto")])])
        let decided = WordCards.deck([source], enrichments: found, files: [file])
        #expect(decided.toDecide.isEmpty)
        #expect(decided.decided.map(\.status) == [.unconfirmed])
    }

    @Test func wordsToDecideFollowTheNewestSource() {
        func source(_ highlight: Highlight, _ name: String, _ changed: TimeInterval) -> Source {
            Source(note: VaultNote(url: URL(filePath: "/v/sources/\(name).md"), path: "sources/\(name).md"),
                   highlights: [highlight], state: .ready, modified: Date(timeIntervalSince1970: changed))
        }
        let deck = WordCards.deck([source(highlight, "A", 1), source(second, "B", 9)],
                                  enrichments: [highlight: enrichment(highlight, "vecchio"), second: enrichment(second, "nuovo")])
        #expect(deck.toDecide.map(\.lemma) == ["nuovo", "vecchio"])
    }

    @Test func dictionaryDefinitionsAreNumberedWithoutTheChosenOne() {
        var word = Word(id: "noun:radice", lemma: "radice", partOfSpeech: .noun, definition: "Uno.", otherSenses: ["Due.", "Tre."])
        func list() -> [String] { word.numberedDefinitions.map { "\($0.number.map(String.init) ?? "-") \($0.text)" } }
        #expect(list() == ["1 Uno.", "2 Due.", "3 Tre."])
        word.meanings = [WordMeaning(definition: "Due.", sentences: [])]
        #expect(list() == ["1 Uno.", "2 Tre."])
        word.meanings.append(WordMeaning(definition: "Uno.", sentences: []))
        #expect(list() == ["- Tre."])
        word.meanings.append(WordMeaning(definition: "Tre.", sentences: []))
        #expect(list().isEmpty)
    }

    @Test func aWordHighlightedTwiceInASentenceIsDecidedTwice() {
        let text = "Un ==gatto== e un ==gatto==."
        let one = WordFixture.highlight("gatto", text, block: "p1")
        var two = one
        two.occurrenceInSentence = 2
        #expect(deck([one, two], []).words.first?.examples.count == 2)
        let file = WordFixture.file(cat, [("Uno.", [WordFixture.sentence("Un gatto e un gatto.", "gatto", block: "p1")])])
        #expect(deck([one, two], [file]).words.first?.examples.map(\.emphasizedOffset) == [14])
    }

    @Test func nothingIsMarkedUntilTheFilesAreRead() {
        #expect(deck([highlight], [], marksUndecided: false).words.map(\.needsDecision) == [false])
    }

    @Test func aCorrectedWordTakesTheSentenceToItsCard() {
        let pentirsi = WordName(lemma: "pentirsi", kind: .verb, auxiliary: "essere")
        let mistaken = WordFixture.highlight("mi pento", "Non ==mi pento==.")
        let source = WordFixture.source([mistaken])
        let file = WordFixture.file(pentirsi, [("Provare rimorso.", [WordFixture.sentence("Non mi pento.", "mi pento")])])
        let deck = WordCards.deck([source], enrichments: [mistaken: enrichment(mistaken, "mi pento", nil, .notFound)], files: [file],
                                  dictionary: [pentirsi.key: DictionaryData(definitions: ["Provare rimorso."], origin: "da pentire", hasEntry: true)])
        #expect(deck.words.map(\.lemma) == ["pentirsi"])
        #expect(deck.words.first?.partOfSpeechLabel == "v. (aus. essere)")
        #expect(deck.words.first?.origin == "da pentire")
        #expect(deck.places[HighlightPlace(notePath: source.note.path, highlight: mistaken)]
                == WordCards.Place(wordID: pentirsi.key, definition: "Provare rimorso."))
    }

    @Test func aWordWhoseSourceIsDeletedKeepsItsCard() throws {
        let word = try #require(WordCards.deck([], enrichments: [:], files: [WordFixture.file(cat, [("Uno.", [saved])])]).words.first)
        #expect(word.lemma == "gatto")
        #expect(word.gender == .masculine)
        #expect(word.meanings.first?.sentences.first?.notePath == nil)
        #expect(!word.needsDecision)
    }

    @Test func aSentenceWhoseSourceMovedElsewhereInTheVaultStillLeadsToIt() throws {
        let text = WordFixture.text(cat, [("Uno.", [saved])])
        let file = try #require(WordFile(note: VaultNote(url: URL(filePath: "/v/words/gatto.md"), path: "words/gatto.md"), text: text,
                                         linkedPaths: ["sources/Prova": "altro/Prova.md"]))
        #expect(WordCards.deck([], enrichments: [:], files: [file]).words.first?.meanings.first?.sentences.first?.notePath == "altro/Prova.md")
    }

    @Test func aSentenceNowInAListOpensItsSourceWithoutTheOldBlock() {
        let inList = WordFixture.highlight("gatto", "Il ==gatto== dorme.", kind: .listItem)
        let sentence = deck([inList], [WordFixture.file(cat, [("Uno.", [saved])])]).words.first?.meanings.first?.sentences.first
        #expect(sentence?.notePath == "sources/Prova.md")
        #expect(sentence?.blockID == nil)
    }

    @Test func aFileWithoutMeaningsHasNoCard() {
        #expect(WordCards.deck([], enrichments: [:], files: [WordFixture.file(cat, [])]).words.isEmpty)
    }

    @Test func wordsNoLongerHighlightedComeLast() {
        func file(_ lemma: String, _ changed: TimeInterval) -> WordFile {
            WordFixture.file(WordName(lemma: lemma, kind: .noun), [("Uno.", [WordFixture.sentence("Un \(lemma).", lemma, source: "sources/Via")])],
                             changed: changed)
        }
        let deck = WordCards.deck([WordFixture.source([second])], enrichments: [second: enrichment(second)],
                                  files: [file("vecchio", 1), file("nuovo", 9)])
        #expect(deck.words.map(\.lemma) == ["gatto", "nuovo", "vecchio"])
    }

    @Test func aSentenceInTwoWordsFilesIsOnBothCards() {
        let other = WordFixture.file(WordName(lemma: "gatto", kind: .adjective), [("Tre.", [saved])])
        let words = deck([highlight], [WordFixture.file(cat, [("Uno.", [saved])]), other]).words
        #expect(words.count == 2)
        #expect(words.allSatisfy { $0.meanings.count == 1 })
    }

    @Test func theSourceScreenShowsTheChoice() throws {
        let source = WordFixture.source([highlight, second])
        let deck = deck([highlight, second], [WordFixture.file(cat, [("Il mio testo.", [saved])])])
        func line(_ highlight: Highlight) -> SourceView.WordLine? {
            SourceView.line(enrichment(highlight), place: deck.places[HighlightPlace(notePath: source.note.path, highlight: highlight)],
                            words: deck.words)
        }
        #expect(line(highlight) == .init(title: "gatto", detail: "Il mio testo.", wordID: "noun:gatto"))
        #expect(line(second) == .init(title: "gatto", detail: "Uno.", wordID: "noun:gatto"))
    }
}

private final class FakeICloud: ICloudFiles {
    var notDownloaded: Set<String>
    init(notDownloaded: Set<String> = []) { self.notDownloaded = notDownloaded }
    func isDownloaded(_ url: URL) -> Bool { !notDownloaded.contains(url.lastPathComponent) }
    func requestDownload(of url: URL) throws {}
}

/// From a highlight in a vault to a saved file and back, without views.
@MainActor
struct WordFilesModelTests {
    private let noun = WordName(lemma: "gatto", kind: .noun, gender: "masculine")

    private func dictionary() throws -> WordDictionary {
        try FixtureDictionary.make([
            .init(word: "gatto", kind: "noun", gender: "masculine", senses: ["Felino.", "Persona furba."], seenAs: [("gatto", "morphit")]),
            .init(word: "gattare", kind: "verb", senses: ["Fare il gatto."], seenAs: [("gatto", "morphit")]),
        ])
    }

    private func vault(_ text: String = "Il ==gatto== dorme. ^p1\n") throws -> URL {
        let vault = try makeTempVault()
        try FileManager.default.createDirectory(at: vault.appending(path: "sources"), withIntermediateDirectories: true)
        try text.write(to: vault.appending(path: "sources/Prova.md"), atomically: true, encoding: .utf8)
        return vault
    }

    /// The cards as a freshly launched app would show them.
    private func launch(_ vault: URL, dictionary: WordDictionary?, icloud: FakeICloud = FakeICloud(),
                        access: WordFileStore.Access = .init()) async -> (files: WordFilesModel, cards: CardsModel, reload: () async -> Void) {
        let sources = SourcesModel(icloud: FakeICloud())
        let files = WordFilesModel(icloud: icloud, access: access, dictionary: dictionary, retryDelay: .milliseconds(1), maximumRetries: 1)
        let cards = CardsModel(dictionary: dictionary)
        let reload = {
            await sources.refresh(vault: vault)
            await files.refresh(vault: vault)
            await cards.update(sources.sources, files: files.files, marksUndecided: files.state == .ready)
        }
        await reload()
        return (files, cards, reload)
    }

    @Test func aVaultWithoutWordsIsReady() async throws {
        let app = await launch(try vault(), dictionary: try dictionary())
        #expect(app.files.state == .ready)
        #expect(app.cards.words.map(\.needsDecision) == [true])
    }

    @Test func aChoiceIsThereAfterARelaunchAndFollowsEditsInObsidian() async throws {
        let (vault, dictionary) = (try vault(), try dictionary())
        let app = await launch(vault, dictionary: dictionary)
        let word = try #require(app.cards.words.first)
        #expect(await app.files.choose("Felino.", for: word.examples[0], of: word, as: noun) == .saved)

        let again = await launch(vault, dictionary: dictionary)
        let saved = try #require(again.cards.words.first)
        #expect(saved.meanings.map(\.definition) == ["Felino."])
        #expect(saved.meanings.first?.sentences.first?.notePath == "sources/Prova.md")
        #expect(saved.examples.isEmpty && !saved.needsDecision)

        let url = vault.appending(path: "words/gatto.md")
        let text = try String(contentsOf: url, encoding: .utf8)
        try text.replacingOccurrences(of: "Felino.", with: "Animale mio.").write(to: url, atomically: true, encoding: .utf8)
        await again.reload()
        #expect(again.cards.words.first?.meanings.map(\.definition) == ["Animale mio."])

        try FileManager.default.removeItem(at: vault.appending(path: "sources/Prova.md"))
        await again.reload()
        #expect(again.cards.words.first?.meanings.first?.sentences.map(\.notePath) == [nil])

        try FileManager.default.removeItem(at: url)
        await again.reload()
        #expect(again.cards.words.isEmpty)
    }

    @Test func anOpenPanelKeepsItsWordWhenAChoiceMovesItToTheOtherList() async throws {
        let app = await launch(try vault(), dictionary: try dictionary())
        let id = try #require(app.cards.deck.toDecide.first?.id)
        let word = try #require(app.cards.word(id))
        #expect(word.meanings.isEmpty)
        #expect(await app.files.choose("Felino.", for: word.examples[0], of: word, as: noun) == .saved)
        await app.reload()
        #expect(app.cards.deck.toDecide.isEmpty)
        #expect(app.cards.deck.decided.map(\.id) == [id])
        #expect(app.cards.word(id)?.meanings.map(\.definition) == ["Felino."])
    }

    @Test func deletingTheFileOfAHighlightedWordMakesItUndecided() async throws {
        let vault = try vault()
        let app = await launch(vault, dictionary: try dictionary())
        let word = try #require(app.cards.words.first)
        _ = await app.files.choose("Felino.", for: word.examples[0], of: word, as: noun)
        try FileManager.default.removeItem(at: vault.appending(path: "words/gatto.md"))
        await app.reload()
        #expect(app.cards.deck.toDecide.map(\.lemma) == ["gatto"])
        #expect(app.cards.deck.decided.isEmpty)
    }

    @Test func aSavedWordHasACardWithoutTheDictionaryOrSources() async throws {
        let vault = try makeTempVault()
        try WordFileStore.save(WordChoice(sentence: WordFixture.sentence("Il gatto dorme.", "gatto"), definition: "Felino.", name: noun), in: vault)
        let app = await launch(vault, dictionary: nil)
        #expect(app.cards.words.map(\.lemma) == ["gatto"])
        #expect(CardsState.of(vault: .open(vault), sourcesState: .noSourcesFolder, sources: [], hasCards: !app.cards.deck.decided.isEmpty,
                              dictionaryMissing: app.cards.dictionaryMissing) == .cards)
    }

    @Test func movingASentenceToAnotherWordBringsItsCardIntoView() async throws {
        let (vault, dictionary) = (try vault(), try dictionary())
        let app = await launch(vault, dictionary: dictionary)
        let word = try #require(app.cards.words.first)
        _ = await app.files.choose("Felino.", for: word.examples[0], of: word, as: noun)
        await app.reload()
        let verb = WordName(lemma: "gattare", kind: .verb)
        let decided = try #require(app.cards.words.first)
        #expect(await app.files.choose("Fare il gatto.", for: decided.meanings[0].sentences[0], of: decided, as: verb)
                == .savedUnderAnotherWord(verb.key))
        #expect(app.files.wordToShow == verb.key)
        await app.reload()
        #expect(app.cards.words.map(\.lemma) == ["gattare"])
    }

    @Test func aRootGivesItsMeaningToEverySentenceOfTheWord() async throws {
        let dictionary = try FixtureDictionary.make([
            .init(word: "corpo", kind: "noun", gender: "masculine", senses: ["Materia.", "Struttura."]),
        ])
        let vault = try vault("Il ==corpicino== tremava. Un ==corpicino== magro. ^p1\n")
        let app = await launch(vault, dictionary: dictionary)
        let word = try #require(app.cards.words.first)
        #expect(app.cards.words.map(\.lemma) == ["corpicino"])
        #expect(word.examples.count == 2 && word.root == nil)
        let name = try #require(word.name)
        #expect(await app.files.choose("Struttura.", for: word.examples[0], of: word, as: name, root: "corpo") == .saved)

        let again = await launch(vault, dictionary: dictionary)
        #expect(WordFileStore.notes(in: vault).map(\.path) == ["words/corpicino.md"])
        #expect(again.cards.words.map(\.lemma) == ["corpicino"])
        #expect(again.cards.deck.decided.map(\.lemma) == ["corpicino"])
        let saved = try #require(again.cards.words.first)
        #expect(saved.root == "corpo")
        #expect(saved.status == .notFound)
        #expect(saved.needsDecision && saved.examples.count == 1)
        #expect(saved.unchosenDefinitions == ["Materia."])
        #expect(saved.forms.isEmpty)
        // The other sentence is offered the root's meanings without entering it again.
        let options = await again.files.options(for: saved.examples[0], of: try #require(saved.name))
        #expect(options.current.definitions == ["Struttura."])
        #expect(options.roots.map(\.definitions) == [["Materia."]])

        // An unused definition of the root goes, as one of the word's own would.
        #expect(await again.files.choose("Mio.", for: saved.meanings[0].sentences[0], of: saved, as: try #require(saved.name)) == .saved)
        #expect(again.files.files.first?.meanings.map(\.definition) == ["Mio."])
        #expect(again.files.files.first?.name.root == "corpo")
    }

    @Test func theRootIsKeptWhenTheOnlySentenceWithAMeaningIsMovedAway() async throws {
        let dictionary = try FixtureDictionary.make([.init(word: "corpo", kind: "noun", gender: "masculine", senses: ["Materia.", "Struttura."])])
        let vault = try vault("Il ==corpicino== tremava. Un ==corpicino== magro. ^p1\n")
        let app = await launch(vault, dictionary: dictionary)
        let word = try #require(app.cards.words.first)
        _ = await app.files.choose("Struttura.", for: word.examples[0], of: word, as: try #require(word.name), root: "corpo")
        await app.reload()
        let saved = try #require(app.cards.words.first)
        let other = WordName(lemma: "altro", kind: .noun)
        _ = await app.files.choose("Mio.", for: saved.meanings[0].sentences[0], of: saved, as: other)
        await app.reload()
        #expect(app.cards.deck.decided.map(\.lemma) == ["altro"])
        let left = try #require(app.cards.deck.toDecide.first)
        #expect(left.lemma == "corpicino" && left.examples.count == 1)
        #expect(left.root == "corpo" && left.status == .notFound)
        #expect(left.unchosenDefinitions == ["Materia.", "Struttura."])
        let options = await app.files.options(for: left.examples[0], of: try #require(left.name))
        #expect(options.roots.map(\.definitions) == [["Materia.", "Struttura."]])
    }

    @Test func aWordCanStillBeMovedToTheTypedOne() async throws {
        let dictionary = try FixtureDictionary.make([.init(word: "corpo", kind: "noun", gender: "masculine", senses: ["Struttura."])])
        let app = await launch(try vault("Il ==corpicino== tremava.\n"), dictionary: dictionary)
        let word = try #require(app.cards.words.first)
        let typed = try #require(await app.files.options(typed: "corpo").first)
        #expect(await app.files.choose("Struttura.", for: word.examples[0], of: word, as: typed.name) == .savedUnderAnotherWord(typed.name.key))
        await app.reload()
        #expect(app.cards.words.map(\.lemma) == ["corpo"])
        #expect(app.cards.words.first?.root == nil)
    }

    @Test func nothingIsSavedWhileAWordFileIsDownloading() async throws {
        let vault = try vault()
        try WordFileStore.save(WordChoice(sentence: WordFixture.sentence("Altro gatto.", "gatto"), definition: "Felino.", name: noun), in: vault)
        let icloud = FakeICloud(notDownloaded: ["gatto.md"])
        let app = await launch(vault, dictionary: try dictionary(), icloud: icloud)
        #expect(app.files.state == .downloading)
        let word = try #require(app.cards.words.first)
        #expect(!word.needsDecision)
        let outcome = await app.files.choose("Felino.", for: word.examples[0], of: word, as: noun)
        #expect(outcome == .failed("I file delle parole si stanno ancora scaricando da iCloud."))
        #expect(WordFileStore.notes(in: vault).count == 1)
        // Once the file has arrived, the next try works and uses it.
        icloud.notDownloaded = []
        #expect(await app.files.choose("Felino.", for: word.examples[0], of: word, as: noun) == .saved)
        #expect(app.files.files.map { $0.meanings.flatMap(\.sentences).count } == [2])
    }

    @Test func aFailedSaveSaysSoAndLeavesTheSentenceUndecided() async throws {
        var access = WordFileStore.Access()
        access.create = { _, _ in throw CocoaError(.fileWriteNoPermission) }
        let app = await launch(try vault(), dictionary: try dictionary(), access: access)
        let word = try #require(app.cards.words.first)
        #expect(await app.files.choose("Felino.", for: word.examples[0], of: word, as: noun) == .failed("Non è stato possibile salvare. Riprova."))
        await app.reload()
        #expect(app.cards.words.map(\.needsDecision) == [true])
    }

    @Test func anEmptyDefinitionIsNotSaved() async throws {
        let vault = try vault()
        let app = await launch(vault, dictionary: try dictionary())
        let word = try #require(app.cards.words.first)
        #expect(await app.files.choose("  \n", for: word.examples[0], of: word, as: noun) == .failed("Scrivi un significato."))
        #expect(WordFileStore.notes(in: vault).isEmpty)
    }
}

private struct FakeTools: LanguageTools {
    func readings(in sentence: String, range: Range<String.Index>) -> [WordReading] {
        sentence[range].split(separator: " ").map { WordReading(surface: String($0), lemma: nil, kind: nil) }
    }
}

struct MeaningOptionsTests {
    private func dictionary() throws -> WordDictionary {
        try FixtureDictionary.make([
            .init(word: "dare", kind: "noun", gender: "masculine", senses: ["Ciò che si deve."], seenAs: [("diede", "wiktionary")]),
            .init(word: "dare", kind: "verb", auxiliary: "avere", senses: ["Consegnare.", "Produrre."], seenAs: [("diede", "morphit")]),
            .init(word: "dare", kind: "verb", auxiliary: "avere", senses: ["Colpire.", "Consegnare."], seenAs: [("diede", "morphit")]),
            .init(word: "vuoto", kind: "verb", senses: [], seenAs: [("diede", "morphit")]),
            .init(word: "lavare", kind: "verb", senses: ["Pulire."]),
        ])
    }
    private let example = WordExample(sentence: "Mi diede ragione.", emphasizedText: "diede")
    private let noun = WordName(lemma: "dare", kind: .noun)
    private let verb = WordName(lemma: "dare", kind: .verb)

    @Test func theWordsOwnMeaningsComeFirstThenOtherWords() throws {
        let options = MeaningOptions.make(for: example, of: noun, chosen: [noun.key: ["La mia."], verb.key: ["Un mio verbo."]],
                                          tools: FakeTools(), in: try dictionary())
        #expect(options.current.definitions == ["La mia.", "Ciò che si deve."])
        #expect(options.others.map(\.name.key) == [verb.key])
        #expect(options.others.first?.name.auxiliary == "avere")
        #expect(options.others.first?.definitions == ["Un mio verbo.", "Consegnare.", "Produrre.", "Colpire."])
    }

    @Test func aWordTheDictionaryDoesNotHaveOffersNoDefinition() throws {
        let unknown = WordExample(sentence: "Ecco xyzzy.", emphasizedText: "xyzzy")
        let options = MeaningOptions.make(for: unknown, of: WordName(lemma: "xyzzy", kind: nil), chosen: [:], tools: FakeTools(), in: try dictionary())
        #expect(options.current.definitions.isEmpty)
        #expect(options.others.isEmpty)
    }

    @Test func aSentenceOnACorrectedCardStillOffersTheLookedUpWord() throws {
        let options = MeaningOptions.make(for: example, of: WordName(lemma: "altro", kind: .noun), chosen: [:], tools: FakeTools(), in: try dictionary())
        #expect(Set(options.others.map(\.name.key)) == [noun.key, verb.key])
    }

    @Test func aTypedFormOffersEveryWordWithThatSpelling() throws {
        let groups = MeaningOptions.typed(" Dare ", chosen: [:], in: try dictionary())
        #expect(groups.map(\.name.key) == [noun.key, verb.key])
        #expect(groups.map(\.definitions) == [["Ciò che si deve."], ["Consegnare.", "Produrre.", "Colpire."]])
    }

    @Test func aRootOffersEveryWordWithThatSpelling() throws {
        let example = WordExample(sentence: "Ecco xyzzy.", emphasizedText: "xyzzy")
        func options(_ name: WordName) throws -> MeaningOptions {
            MeaningOptions.make(for: example, of: name, chosen: [name.key: ["Mio."]], tools: FakeTools(), in: try dictionary())
        }
        let word = try options(WordName(lemma: "xyzzy", kind: nil, root: "dare"))
        #expect(word.current.definitions == ["Mio."])
        #expect(word.roots.map(\.name.key) == [noun.key, verb.key])
        #expect(try options(WordName(lemma: "xyzzy", kind: nil, root: "lavarsi")).roots.map(\.definitions) == [["Pulire."]])
        #expect(try options(WordName(lemma: "xyzzy", kind: nil, root: "boh")).roots.map(\.definitions) == [[]])
        // A word the dictionary has keeps its own definitions.
        let listed = try options(WordName(lemma: "lavare", kind: .verb, root: "dare"))
        #expect(listed.roots.isEmpty)
        #expect(listed.current.definitions == ["Mio.", "Pulire."])
    }

    @Test func aTypedReflexiveVerbUsesThePlainVerb() throws {
        let groups = MeaningOptions.typed("lavarsi", chosen: [:], in: try dictionary())
        #expect(groups.map(\.name) == [WordName(lemma: "lavarsi", kind: .verb, auxiliary: "essere")])
        #expect(groups.first?.definitions == ["Pulire."])
    }

    @Test func aTypedFormTheDictionaryDoesNotHaveCanBeWrittenFor() throws {
        #expect(MeaningOptions.typed("boh", chosen: [:], in: try dictionary()) == [.init(name: WordName(lemma: "boh", kind: nil), definitions: [])])
        #expect(MeaningOptions.typed("dare la colpa", chosen: [:], in: nil).map(\.name.kind) == [.phrase])
        #expect(MeaningOptions.typed("  ", chosen: [:], in: try dictionary()).isEmpty)
    }
}
