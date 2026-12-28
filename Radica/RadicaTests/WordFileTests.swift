import Foundation
import Testing
@testable import Radica

/// Invented word files and highlights shared by the word file tests.
enum WordFixture {
    static func sentence(_ sentence: String, _ marked: String, source: String = "sources/Prova", block: String? = nil) -> SavedSentence {
        SavedSentence(WordExample(sentence: sentence, emphasizedText: marked, notePath: source + ".md", blockID: block))!
    }

    static func text(_ name: WordName, _ meanings: [(String, [SavedSentence])]) -> String {
        var layout = WordFileLayout(WordFileLayout.newFile(name, id: "abc12345"))!
        for (definition, sentences) in meanings { for sentence in sentences { layout.add(sentence, to: definition) } }
        return layout.text
    }

    static func file(_ name: WordName, _ meanings: [(String, [SavedSentence])], changed: TimeInterval = 0) -> WordFile {
        file(text(name, meanings), name: name.lemma, changed: changed)!
    }

    static func file(_ text: String, name: String = "parola", changed: TimeInterval = 0) -> WordFile? {
        WordFile(note: VaultNote(url: URL(filePath: "/vault/words/\(name).md"), path: "words/\(name).md"), text: text,
                 modified: Date(timeIntervalSince1970: changed))
    }

    static func highlight(_ text: String, _ sentence: String, block: String? = nil, kind: BlockKind = .paragraph) -> Highlight {
        Highlight(text: text, sentence: sentence, paragraph: sentence, blockKind: kind, blockID: block, occurrence: 1)
    }

    static func source(_ highlights: [Highlight], _ name: String = "Prova", changed: TimeInterval = 1) -> Source {
        Source(note: VaultNote(url: URL(filePath: "/vault/sources/\(name).md"), path: "sources/\(name).md"),
               highlights: highlights, state: .ready, modified: Date(timeIntervalSince1970: changed))
    }
}

struct WordFileTests {
    private let verb = WordName(lemma: "aggiornare", kind: .verb, auxiliary: "avere")
    private let phone = WordFixture.sentence("Devo aggiornare il telefono stasera.", "aggiornare", source: "sources/Esempi di prova", block: "e2bbbb")
    private let group = WordFixture.sentence("Domani aggiorno il gruppo.", "aggiorno")

    private func layout(_ text: String) throws -> WordFileLayout { try #require(WordFileLayout(text)) }

    // MARK: Ids

    @Test func anIDChangesOnlyTheEndOfTheDefinition() throws {
        let text = WordFixture.text(verb, [("Rendere attuale.", [phone]), ("Informare.", [group])]) + "\nLa mia nota.\n"
        var layout = try layout(text)
        layout.setID("s-4kd9qx", of: "Informare.", replacing: nil)
        #expect(layout.text == text.replacing("> Informare.", with: "> Informare. ^s-4kd9qx"))
        #expect(layout.meanings.map(\.id) == [nil, "s-4kd9qx"])
        #expect(layout.meanings.map(\.definition) == ["Rendere attuale.", "Informare."])
        // Another file, or a definition that has changed.
        let same = layout.text
        layout.setID("s-aaaaaa", of: "Informare.", replacing: nil)
        layout.setID("s-aaaaaa", of: "Altro.", replacing: nil)
        #expect(layout.text == same)
        layout.setID("s-bbbbbb", of: "Informare.", replacing: "s-4kd9qx")
        #expect(layout.text == text.replacing("> Informare.", with: "> Informare. ^s-bbbbbb"))
    }

    @Test func anIDGoesAfterTheLastLineOfALongDefinition() throws {
        let text = WordFixture.text(verb, [("Rendere attuale.", [phone])])
        for ending in ["\n", "\r\n"] {
            // The second line lost its `>`.
            let long = text.replacing("> Rendere attuale.", with: "> Rendere\nattuale.  ").replacing("\n", with: ending)
            var layout = try layout(long)
            #expect(layout.meanings.map(\.definition) == ["Rendere attuale."])
            layout.setID("s-4kd9qx", of: "Rendere attuale.", replacing: nil)
            #expect(layout.text == long.replacing("attuale.  ", with: "attuale. ^s-4kd9qx"))
            #expect(layout.meanings.map(\.id) == ["s-4kd9qx"])
        }
    }

    @Test func theUsersOwnBlockIDIsTheID() throws {
        let text = WordFixture.text(verb, [("Rendere attuale.", [phone])]).replacing("attuale.", with: "attuale. ^il-mio-1")
        #expect(try layout(text).meanings.map(\.id) == ["il-mio-1"])
        // Text that only looks like one.
        let escaped = WordFixture.text(verb, [("Segno ^abc", [phone])])
        #expect(try layout(escaped).meanings == [SavedMeaning(definition: "Segno ^abc", sentences: [phone])])
    }

    @Test func aMeaningKeepsItsIDWhenSentencesChange() throws {
        var layout = try layout(WordFixture.text(verb, [("Rendere attuale.", [phone])]))
        layout.setID("s-4kd9qx", of: "Rendere attuale.", replacing: nil)
        layout.add(group, to: "Rendere attuale.")
        layout.remove(phone, dictionary: ["Rendere attuale."])
        #expect(layout.meanings == [SavedMeaning(definition: "Rendere attuale.", sentences: [group], id: "s-4kd9qx")])
        layout.remove(group, dictionary: ["Rendere attuale."])
        #expect(layout.meanings.isEmpty)
    }

    // MARK: Layout

    @Test func aNewFileHasThePlannedLayout() {
        let text = WordFixture.text(verb, [("Rendere qualcosa attuale, con le novità.", [phone])])
        #expect(text == """
            ---
            radica_schema: word-schema-1
            radica_word_id: abc12345
            lemma: aggiornare
            part_of_speech: verb
            auxiliary:
              - avere
            ---
            > [!abstract]+ Esempi
            > ### Senso 1
            > Rendere qualcosa attuale, con le novità.
            >
            > - "Devo **aggiornare** il telefono stasera." [[sources/Esempi di prova#^e2bbbb|Esempi di prova]]

            """)
    }

    @Test(arguments: [EntryKind.noun, .verb, .adjective, .adverb, .phrase, .other, nil],
          [nil, "masculine", "feminine", "masculine,feminine"] as [String?])
    func theWordReadsBack(kind: EntryKind?, gender: String?) throws {
        let name = WordName(lemma: "potere", kind: kind, gender: kind == .noun ? gender : nil)
        #expect(try layout(WordFileLayout.newFile(name)).name == name)
    }

    @Test(arguments: ["avere", "essere", "avere,essere"])
    func theAuxiliaryReadsBack(auxiliary: String) throws {
        let name = WordName(lemma: "correre", kind: .verb, auxiliary: auxiliary)
        #expect(try layout(WordFileLayout.newFile(name)).name == name)
    }

    @Test(arguments: ["no", "l'altro ieri", "a: b", "\"virgolette\"", "e/o", "c\\d", "50%", "#uno"])
    func anyLemmaReadsBack(lemma: String) throws {
        #expect(try layout(WordFileLayout.newFile(WordName(lemma: lemma, kind: nil))).name.lemma == lemma)
    }

    @Test(arguments: ["- con un trattino", "1. primo", "> citazione", "# titolo", "un *asterisco* e **due**", "a_b_c [x] [[y]]",
                      "costa 5$ e 6$", "==segnato== e ~~tolto~~ %%nascosto%%", "barra \\ rovescia \\* e \\", "x^2 ^abc", "<b>html</b>",
                      "  spazi \n su due   righe "])
    func textWithMarkdownCharactersReadsBack(text: String) throws {
        let sentence = try #require(SavedSentence(WordExample(sentence: "\(text) parola*x \(text)", emphasizedText: "parola*x",
                                                              notePath: "sources/Prova.md")))
        let read = try #require(layout(WordFixture.text(verb, [(text, [sentence])])).meanings.first)
        #expect(read.definition == MarkdownText.oneLine(text))
        #expect(read.sentences == [sentence])
        #expect(read.sentences.first?.marked == "parola*x")
    }

    @Test func aQuotedSentenceReadsBack() throws {
        let sentence = WordFixture.sentence("\"Vieni?\" chiese \"lui\"", "chiese")
        #expect(try #require(SavedSentence(item: sentence.item)) == sentence)
    }

    @Test func aFileWithoutAWordIDIsIgnored() {
        #expect(WordFixture.file("> [!abstract]+ Esempi\n> ### Senso 1\n> Testo.\n") == nil)
        #expect(WordFixture.file("---\nlemma: x\n---\n### Senso 1\nTesto.\n") == nil)
        #expect(WordFixture.file("---\nradica_word_id:\nlemma: x\n---\n") == nil)
    }

    @Test func linesThatLostTheirMarkAreRead() throws {
        let text = WordFixture.text(verb, [("Uno.", [phone, group])]).replacingOccurrences(of: "> - \"Domani", with: "- \"Domani")
            .replacingOccurrences(of: "> Uno.", with: "Uno.")
        #expect(try layout(text).meanings == [SavedMeaning(definition: "Uno.", sentences: [phone, group])])
    }

    @Test func aDefinitionOnTwoLinesWithABlockIDIsRead() throws {
        let text = WordFixture.text(verb, [("Uno.", [phone])]).replacingOccurrences(of: "> Uno.", with: "> Uno\n> e due. ^s-2mf8")
        #expect(try layout(text).meanings.first?.definition == "Uno e due.")
    }

    @Test func aSourceNameThatCannotBeLinkedGivesNoLine() {
        #expect(SavedSentence(WordExample(sentence: "a b", emphasizedText: "a", notePath: "sources/C# [1].md")) == nil)
    }

    @Test func aLinkInANoteAfterTheSourceIsNotTheSource() throws {
        let sentence = try #require(SavedSentence(item: group.item + " vedi [[Nota]]"))
        #expect(sentence.target == "sources/Prova")
        #expect(sentence.hasSameText(as: group))
        #expect(sentence.item.hasSuffix("vedi [[Nota]]"))
    }

    @Test func aListAfterTheBoxIsNotPartOfIt() throws {
        let text = WordFixture.text(verb, [("Uno.", [phone])]) + "\n- una **mia** nota [[sources/Prova]]\n"
        var file = try layout(text)
        #expect(file.meanings == [SavedMeaning(definition: "Uno.", sentences: [phone])])
        file.add(group, to: "Due.")
        #expect(file.text == WordFixture.text(verb, [("Uno.", [phone]), ("Due.", [group])]) + "\n- una **mia** nota [[sources/Prova]]\n")
        // An empty line that lost its mark does not end the box.
        let split = WordFixture.text(verb, [("Uno.", [phone, group])]).replacingOccurrences(of: ">\n", with: "\n")
        #expect(try layout(split).meanings.first?.sentences == [phone, group])
    }

    // MARK: Root

    private let small = WordName(lemma: "corpicino", kind: nil)

    @Test(arguments: ["\n", "\r\n"])
    func aRootIsAddedAndChangedOnItsOwnLine(ending: String) throws {
        func text(_ root: String) -> String {
            ("---\nradica_word_id: abc12345\nlemma: corpicino\n\(root)tags:\n  - mia\nnota: x\n---\nUna mia nota.\n\n> [!abstract]+ Esempi\n> ### Senso 1\n> Mio.\n")
                .replacingOccurrences(of: "\n", with: ending)
        }
        var file = try layout(text(""))
        #expect(file.name.root == nil)
        file.setRoot("corpo")
        #expect(file.text == text("root: corpo\n"))
        #expect(file.name == WordName(lemma: "corpicino", kind: nil, root: "corpo"))
        #expect(file.name.key == small.key)
        #expect(file.meanings.map(\.definition) == ["Mio."])
        file.setRoot("corpo")
        #expect(file.text == text("root: corpo\n"))
        // A root the user corrected, also as a list or a link.
        for written in ["root: mano\n", "root:\n  - mano\n", "root: \"[[mano]]\"\n", "root: \"[[words/mano (s.).md|la mano]]\"\n",
                        "root:\n  - \"[[mano#Esempi]]\"\n", "root: [[mano]]\n"] {
            var corrected = try layout(text(written))
            #expect(corrected.name.root == "mano")
            corrected.setRoot("corpo")
            #expect(corrected.text == text("root: corpo\n"))
            #expect(corrected.meanings.map(\.definition) == ["Mio."])
        }
        #expect(try layout(text("root:\n")).name.root == nil)
    }

    @Test func replacingAListOfRootsKeepsTheCommentsInIt() throws {
        func text(_ root: String) -> String { "---\nradica_word_id: abc12345\nlemma: corpicino\n\(root)tags: mia\n---\nNota.\n" }
        var file = try layout(text("root:\n  # da: rivedere\n  - mano\n\n# mio\n- dito\n"))
        #expect(file.name.root == "mano")
        file.setRoot("corpo")
        #expect(file.text == text("root: corpo\n  # da: rivedere\n\n# mio\n"))
        #expect(try layout(file.text).name.root == "corpo")
        file.add(phone, to: "Uno.")
        #expect(file.text.contains("\nNota.\n") && file.meanings.count == 1)
    }

    @Test func aRootInANewFileReadsBack() throws {
        let name = WordName(lemma: "corpicino", kind: nil, root: "sì")
        #expect(try layout(WordFileLayout.newFile(name)).name == name)
    }

    // MARK: Edits

    private let edited = """
        ---
        radica_word_id: abc12345
        tags:
          - mio
        lemma: aggiornare
        nota: "mia: nota"
        ---
        Una mia riga.

        > [!abstract]+ Esempi
        > ### Senso 1
        > Uno.
        >
        > - "Devo **aggiornare** il telefono." [[Prova|la mia etichetta]] un mio commento
        > Un mio appunto.

        Dopo la scatola.
        """

    @Test func anotherSentenceGoesUnderItsMeaning() throws {
        var file = try layout(edited)
        file.add(group, to: "Uno.")
        #expect(file.text == edited.replacingOccurrences(of: "un mio commento\n", with: "un mio commento\n> \(group.item)\n"))
        let once = file.text
        file.add(group, to: "Uno.")
        #expect(file.text == once)
    }

    @Test func anotherMeaningGoesInsideTheBox() throws {
        var file = try layout(edited)
        file.add(group, to: "Due.")
        #expect(file.text == edited.replacingOccurrences(
            of: "Un mio appunto.\n", with: "Un mio appunto.\n>\n> ### Senso 2\n> Due.\n>\n> \(group.item)\n"))
    }

    @Test func editsKeepWindowsLineEndings() throws {
        let windows = edited.replacingOccurrences(of: "\n", with: "\r\n")
        var file = try layout(windows)
        #expect(file.text == windows)
        file.add(group, to: "Due.")
        #expect(file.text.replacingOccurrences(of: "\r\n", with: "").contains("\n") == false)
        #expect(file.meanings.map(\.definition) == ["Uno.", "Due."])
    }

    @Test func removingASentenceKeepsAMeaningWithOtherText() throws {
        var file = try layout(edited)
        let sentence = try #require(file.meanings.first?.sentences.first)
        file.remove(sentence, dictionary: ["Uno."])
        #expect(file.text == edited.replacingOccurrences(of: "> \(sentence.item)\n", with: ""))
    }

    @Test func anEmptiedDictionaryDefinitionIsRemovedAndAnOwnOneKept() throws {
        let text = WordFixture.text(verb, [("Uno.", [phone]), ("Mia.", [group])])
        var file = try layout(text)
        file.remove(phone, dictionary: ["Uno.", "Tre."])
        #expect(file.meanings == [SavedMeaning(definition: "Mia.", sentences: [group])])
        file.remove(group, dictionary: ["Uno.", "Tre."])
        #expect(file.meanings == [SavedMeaning(definition: "Mia.", sentences: [])])
        file.add(group, to: "Mia.")
        #expect(file.meanings == [SavedMeaning(definition: "Mia.", sentences: [group])])
    }

    @Test func movingTheOnlySentenceReplacesTheMeaning() throws {
        var file = try layout(WordFixture.text(verb, [("Uno.", [phone])]))
        file.remove(phone, dictionary: ["Uno.", "Due."])
        #expect(file.meanings.isEmpty)
        file.add(phone, to: "Due.")
        #expect(file.text == WordFixture.text(verb, [("Due.", [phone])]))
    }

    @Test func aDeletedBoxIsWrittenAgain() throws {
        var file = try layout("---\nradica_word_id: x\nlemma: y\n---\nSolo testo.\n")
        file.add(phone, to: "Uno.")
        #expect(file.text.contains("Solo testo.\n\n> [!abstract]+ Esempi\n> ### Senso 1\n"))
        #expect(file.meanings == [SavedMeaning(definition: "Uno.", sentences: [phone])])
    }
}

struct WordMatchingTests {
    private let name = WordName(lemma: "gatto", kind: .noun)

    private func matched(_ saved: SavedSentence, _ sources: [Source]) -> [HighlightPlace] {
        Array(WordMatching.matches([WordFixture.file(name, [("Felino.", [saved])])], in: sources).keys)
    }

    @Test func aBlockIDAddedLaterKeepsTheMatch() {
        let saved = WordFixture.sentence("Il gatto dorme.", "gatto")
        #expect(matched(saved, [WordFixture.source([WordFixture.highlight("gatto", "Il ==gatto== dorme.", block: "p1")])]).count == 1)
    }

    @Test func anEditedSentenceIsFoundByItsBlock() {
        let saved = WordFixture.sentence("Il gatto dorme.", "gatto", block: "p1")
        let edited = WordFixture.highlight("gatto", "Il ==gatto== nero dorme.", block: "p1")
        #expect(matched(saved, [WordFixture.source([edited])]).map(\.highlight) == [edited])
        let another = WordFixture.highlight("gatto", "Un altro ==gatto==.", block: "p1")
        #expect(matched(saved, [WordFixture.source([edited, another])]).isEmpty)
    }

    @Test func aHighlightInAListIsFoundByItsSentence() {
        let saved = WordFixture.sentence("Il gatto dorme.", "gatto")
        #expect(matched(saved, [WordFixture.source([WordFixture.highlight("gatto", "Il ==gatto== dorme.", kind: .listItem)])]).count == 1)
    }

    @Test func theSameSentenceInAnotherSourceDoesNotMatch() {
        let highlight = WordFixture.highlight("gatto", "Il ==gatto== dorme.", block: "p1")
        let places = matched(WordFixture.sentence("Il gatto dorme.", "gatto", block: "p1"),
                             [WordFixture.source([highlight]), WordFixture.source([highlight], "Altra")])
        #expect(places.map(\.notePath) == ["sources/Prova.md"])
    }

    @Test func theBlockHasToAgreeWhileItIsThere() {
        let first = WordFixture.highlight("gatto", "Il ==gatto== dorme.", block: "p1")
        let second = WordFixture.highlight("gatto", "Il ==gatto== dorme.", block: "p2")
        let saved = WordFixture.sentence("Il gatto dorme.", "gatto", block: "p1")
        #expect(matched(saved, [WordFixture.source([first, second])]).map(\.highlight) == [first])
        #expect(matched(saved, [WordFixture.source([second])]).map(\.highlight) == [second])
    }

    @Test func aBlockThatIsStillThereWithoutItsHighlightKeepsTheChoice() {
        var source = WordFixture.source([WordFixture.highlight("gatto", "Il ==gatto== dorme.", block: "p2")])
        source.blockIDs = ["p1", "p2"]
        #expect(matched(WordFixture.sentence("Il gatto dorme.", "gatto", block: "p1"), [source]).isEmpty)
    }

    @Test func aDeletedLineLeavesTheHighlightWithoutAMatch() {
        let sources = [WordFixture.source([WordFixture.highlight("gatto", "Il ==gatto== dorme.")])]
        #expect(WordMatching.matches([WordFixture.file(name, [])], in: sources).isEmpty)
    }

    @Test func aLinkThatObsidianShortenedStillLeadsToTheSource() {
        let saved = SavedSentence(item: "- \"Il **gatto** dorme.\" [[Perche\u{301}|x]]")
        #expect(saved?.links(to: "sources/Perché.md") == true)
        #expect(saved?.links(to: "sources/Il Perché.md") == false)
    }
}
