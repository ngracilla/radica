import Foundation
import Testing
@testable import Radica

struct WordFileStoreTests {
    private let verb = WordName(lemma: "potere", kind: .verb, auxiliary: "avere,essere")
    private let noun = WordName(lemma: "potere", kind: .noun, gender: "masculine")
    private let sentence = WordFixture.sentence("Vorrei potere.", "potere")
    private let other = WordFixture.sentence("Non può venire.", "può")
    private struct Failure: Error {}

    private func files(_ vault: URL) -> [WordFile] { WordFileStore.read(WordFileStore.notes(in: vault), in: vault).files }
    private func text(_ name: String, _ vault: URL) throws -> String {
        try String(contentsOf: vault.appending(path: "words/\(name).md"), encoding: .utf8)
    }
    private func write(_ text: String, _ name: String, _ vault: URL) throws {
        let url = vault.appending(path: "words/\(name).md")
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try text.write(to: url, atomically: true, encoding: .utf8)
    }
    private func names(_ vault: URL) -> [String] { WordFileStore.notes(in: vault).map(\.path) }

    @Test func theFirstChoiceMakesTheFolderAndTheFile() throws {
        let vault = try makeTempVault()
        #expect(files(vault).isEmpty)
        try WordFileStore.save(WordChoice(sentence: sentence, definition: "Riuscire.", name: verb), in: vault)
        #expect(names(vault) == ["words/potere.md"])
        #expect(files(vault).first?.name == verb)
        #expect(files(vault).first?.meanings == [SavedMeaning(definition: "Riuscire.", sentences: [sentence])])
    }

    @Test func moreChoicesGoInTheSameFile() throws {
        let vault = try makeTempVault()
        try WordFileStore.save(WordChoice(sentence: sentence, definition: "Riuscire.", name: verb), in: vault)
        try WordFileStore.save(WordChoice(sentence: other, definition: "Avere il permesso.", name: verb), in: vault)
        #expect(names(vault).count == 1)
        #expect(files(vault).first?.meanings.map(\.sentences) == [[sentence], [other]])
    }

    @Test func aRenamedFileIsStillTheWords() throws {
        let vault = try makeTempVault()
        try write(WordFixture.text(verb, [("Riuscire.", [sentence])]), "un nome mio", vault)
        try WordFileStore.save(WordChoice(sentence: other, definition: "Riuscire.", name: verb), in: vault)
        #expect(names(vault) == ["words/un nome mio.md"])
    }

    @Test func aTakenNameIsLeftAlone() throws {
        let vault = try makeTempVault()
        try write("La mia nota.", "Potere", vault)
        try WordFileStore.save(WordChoice(sentence: sentence, definition: "Riuscire.", name: verb), in: vault)
        try WordFileStore.save(WordChoice(sentence: other, definition: "Forza.", name: noun), in: vault)
        #expect(try text("Potere", vault) == "La mia nota.")
        #expect(Set(names(vault)) == ["words/Potere.md", "words/potere (v.).md", "words/potere (s.).md"])
    }

    @Test func fileNamesAreSafe() {
        #expect(WordFileStore.fileName(for: WordName(lemma: "e/o: [x]", kind: nil), taken: []) == "e o x.md")
        #expect(WordFileStore.fileName(for: WordName(lemma: "???", kind: nil), taken: ["parola.md"]) == "parola 2.md")
        #expect(WordFileStore.fileName(for: noun, taken: ["potere.md", "potere (s.).md"]) == "potere (s.) 2.md")
    }

    @Test func aFileChangedBeforeSavingKeepsBothChanges() throws {
        let vault = try makeTempVault()
        try WordFileStore.save(WordChoice(sentence: sentence, definition: "Riuscire.", name: verb), in: vault)
        let hasChanged = Flag()
        var access = WordFileStore.Access()
        access.replace = { text, url, loaded in
            if hasChanged.raise() { try (String(contentsOf: url, encoding: .utf8) + "\nUna nota mia.\n").write(to: url, atomically: true, encoding: .utf8) }
            return try VaultFiles.replace(text, at: url, ifStill: loaded)
        }
        try WordFileStore.save(WordChoice(sentence: other, definition: "Riuscire.", name: verb), in: vault, access: access)
        #expect(try text("potere", vault).contains("Una nota mia."))
        #expect(files(vault).first?.meanings.first?.sentences == [sentence, other])
    }

    @Test func aFileThatKeepsChangingIsReportedAsNotSaved() throws {
        let vault = try makeTempVault()
        try WordFileStore.save(WordChoice(sentence: sentence, definition: "Riuscire.", name: verb), in: vault)
        var access = WordFileStore.Access()
        access.replace = { _, _, _ in false }
        #expect(throws: WordFileError.notSaved) {
            try WordFileStore.save(WordChoice(sentence: other, definition: "Riuscire.", name: verb), in: vault, access: access)
        }
    }

    @Test func aFailedFirstChoiceLeavesNoFile() throws {
        let vault = try makeTempVault()
        var access = WordFileStore.Access()
        access.create = { _, _ in throw Failure() }
        #expect(throws: WordFileError.notSaved) {
            try WordFileStore.save(WordChoice(sentence: sentence, definition: "Riuscire.", name: verb), in: vault, access: access)
        }
        #expect(files(vault).isEmpty)
    }

    @Test func aFailedChangeKeepsTheEarlierMeaning() throws {
        let vault = try makeTempVault()
        try WordFileStore.save(WordChoice(sentence: sentence, definition: "Riuscire.", name: verb), in: vault)
        let before = try text("potere", vault)
        var access = WordFileStore.Access()
        access.replace = { _, _, _ in throw Failure() }
        #expect(throws: WordFileError.notSaved) {
            try WordFileStore.save(WordChoice(sentence: sentence, definition: "Altro.", name: verb, from: verb.key,
                                              fromDefinitions: ["Riuscire."]), in: vault, access: access)
        }
        #expect(try text("potere", vault) == before)
    }

    @Test func aChangedChoiceMovesInsideTheFile() throws {
        let vault = try makeTempVault()
        try WordFileStore.save(WordChoice(sentence: sentence, definition: "Riuscire.", name: verb), in: vault)
        try WordFileStore.save(WordChoice(sentence: sentence, definition: "Altro.", name: verb, from: verb.key,
                                          fromDefinitions: ["Riuscire."]), in: vault)
        #expect(files(vault).first?.meanings == [SavedMeaning(definition: "Altro.", sentences: [sentence])])
    }

    @Test func movingToAnotherWordWritesTheNewFileFirst() throws {
        let vault = try makeTempVault()
        try WordFileStore.save(WordChoice(sentence: sentence, definition: "Riuscire.", name: verb), in: vault)
        let move = WordChoice(sentence: sentence, definition: "Forza.", name: noun, from: verb.key, fromDefinitions: ["Riuscire."])
        let newFile = vault.appending(path: "words/potere (s.).md")
        let newFileCameFirst = Flag()
        var access = WordFileStore.Access()
        access.replace = { text, url, loaded in
            if FileManager.default.fileExists(atPath: newFile.path) { _ = newFileCameFirst.raise() }
            return try VaultFiles.replace(text, at: url, ifStill: loaded)
        }
        try WordFileStore.save(move, in: vault, access: access)
        #expect(newFileCameFirst.isRaised)
        #expect(files(vault).first { $0.name.kind == .noun }?.meanings.map(\.definition) == ["Forza."])
        #expect(files(vault).first { $0.name.kind == .verb }?.meanings.isEmpty == true)
    }

    @Test func aMoveThatStopsHalfWayKeepsTheSentenceInBoth() throws {
        let vault = try makeTempVault()
        try WordFileStore.save(WordChoice(sentence: sentence, definition: "Riuscire.", name: verb), in: vault)
        var access = WordFileStore.Access()
        access.replace = { _, _, _ in throw Failure() }
        #expect(throws: WordFileError.notRemovedFromOldWord) {
            try WordFileStore.save(WordChoice(sentence: sentence, definition: "Forza.", name: noun, from: verb.key), in: vault, access: access)
        }
        #expect(files(vault).map { $0.meanings.flatMap(\.sentences) } == [[sentence], [sentence]])
    }

    @Test func anUnreadableFileStopsTheSave() throws {
        let vault = try makeTempVault()
        try write("x", "rotto", vault)
        var access = WordFileStore.Access()
        access.read = { _ in throw Failure() }
        #expect(throws: WordFileError.unreadable("rotto")) {
            try WordFileStore.save(WordChoice(sentence: sentence, definition: "Forza.", name: noun), in: vault, access: access)
        }
        #expect(names(vault) == ["words/rotto.md"])
    }
}

/// Raised once, from any thread.
private final class Flag: @unchecked Sendable {
    private let lock = NSLock()
    private var raised = false
    var isRaised: Bool { lock.withLock { raised } }
    /// True the first time.
    func raise() -> Bool { lock.withLock { defer { raised = true }; return !raised } }
}
