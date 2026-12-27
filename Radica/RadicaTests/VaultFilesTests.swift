import Foundation
import Testing
@testable import Radica

/// A temporary folder standing in for a vault.
func makeTempVault() throws -> URL {
    let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    return folder
}

struct VaultFilesTests {
    private func note(_ text: String) throws -> URL {
        let url = try makeTempVault().appending(path: "note.md")
        try VaultFiles.create(text, at: url)
        return url
    }

    @Test func listsMarkdownNotesInSubfoldersWithoutHiddenFiles() throws {
        let vault = try makeTempVault()
        let fm = FileManager.default
        try fm.createDirectory(at: vault.appending(path: "Inbox"), withIntermediateDirectories: true)
        try fm.createDirectory(at: vault.appending(path: ".obsidian"), withIntermediateDirectories: true)
        for path in ["a.md", "Inbox/b.md", ".obsidian/c.md", ".hidden.md", "d.txt", "e.png"] {
            try VaultFiles.create("x", at: vault.appending(path: path))
        }
        #expect(VaultFiles.notes(in: vault).map(\.path) == ["a.md", "Inbox/b.md"])
    }

    @Test func listsNothingForAnEmptyVault() throws {
        #expect(VaultFiles.notes(in: try makeTempVault()).isEmpty)
    }

    @Test func readsTheTextUnchanged() throws {
        let text = "---\nk: 1\n---\nCiao, è già così.\n"
        #expect(try VaultFiles.read(try note(text)) == text)
    }

    @Test func createNeverReplacesAnExistingNote() throws {
        let url = try note("first")
        #expect(throws: (any Error).self) { try VaultFiles.create("second", at: url) }
        #expect(try VaultFiles.read(url) == "first")
    }

    @Test func replacesOnlyANoteThatIsUnchanged() throws {
        let url = try note("old")
        let other = url.deletingLastPathComponent().appending(path: "other.md")
        try VaultFiles.create("keep", at: other)
        #expect(try VaultFiles.replace("new", at: url, ifStill: "old"))
        #expect(try VaultFiles.read(url) == "new")
        #expect(try !VaultFiles.replace("mine", at: url, ifStill: "old"))
        #expect(try VaultFiles.read(url) == "new")
        #expect(try VaultFiles.read(other) == "keep")
        #expect(VaultFiles.notes(in: url.deletingLastPathComponent()).count == 2)
    }

    @Test(arguments: [
        ("body", "---\nk: 2\n---\nbody"),
        ("---\na: 1\n---\nbody", "---\na: 1\nk: 2\n---\nbody"),
        ("---\nk: 1\na: 1\n---\nbody", "---\nk: 2\na: 1\n---\nbody"),
        ("---\r\na: 1\r\n---\r\nbody", "---\r\na: 1\r\nk: 2\r\n---\r\nbody"),
        ("---\r\nk: 1\r\n---\r\nbody", "---\r\nk: 2\r\n---\r\nbody"),
        ("one\r\ntwo", "---\r\nk: 2\r\n---\r\none\r\ntwo"),
    ])
    func setsAProperty(text: String, expected: String) {
        #expect(VaultFiles.settingProperty("k", to: "2", in: text) == expected)
    }

    @Test(arguments: ["/var/mobile/Vault", "/private/var/mobile/Vault"], ["/var/mobile/Vault", "/private/var/mobile/Vault"])
    func aPathInTheVaultDoesNotDependOnPrivate(folder: String, root: String) {
        let file = URL(filePath: folder + "/sources/Prova.md")
        #expect(VaultFiles.relativePath(of: file, in: URL(filePath: root, directoryHint: .isDirectory)) == "sources/Prova.md")
    }
}
