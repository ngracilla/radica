import Foundation
import Testing
@testable import Radica

private struct FakeICloud: ICloudFiles {
    var notDownloaded: Set<String> = []
    func isDownloaded(_ url: URL) -> Bool { !notDownloaded.contains(url.lastPathComponent) }
    func requestDownload(of url: URL) throws {}
    func conflictVersions(of url: URL) -> [ConflictVersion] { [] }
    func resolve(_ versions: [ConflictVersion], of url: URL) {}
}

private func write(_ text: String, _ path: String, in vault: URL) throws {
    let url = vault.appending(path: path)
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try text.write(to: url, atomically: true, encoding: .utf8)
}

@MainActor
struct SourcesTests {
    @Test func reportsAMissingSourcesFolder() async throws {
        let vault = try makeTempVault()
        let model = SourcesModel(icloud: FakeICloud())
        await model.refresh(vault: vault)
        #expect(model.state == .noSourcesFolder)
    }

    @Test func findsHighlightsInSourcesAndSubfoldersOnly() async throws {
        let vault = try makeTempVault()
        try write("Una ==parola== qui.", "sources/a.md", in: vault)
        try write("Un ==altro== caso.", "sources/deep/b.md", in: vault)
        try write("Fuori ==cartella==.", "other/c.md", in: vault)
        let model = SourcesModel(icloud: FakeICloud())
        await model.refresh(vault: vault)
        #expect(model.state == .ready)
        #expect(model.sources.map(\.note.path) == ["sources/a.md", "sources/deep/b.md"])
        #expect(model.sources.map { $0.highlights.map(\.text) } == [["parola"], ["altro"]])
    }

    @Test func scanningLeavesFilesUnchanged() async throws {
        let vault = try makeTempVault()
        let text = "---\ntitle: x\n---\nUna ==parola== qui.\n"
        try write(text, "sources/a.md", in: vault)
        let before = try Data(contentsOf: vault.appending(path: "sources/a.md"))
        let model = SourcesModel(icloud: FakeICloud())
        await model.refresh(vault: vault)
        #expect(try Data(contentsOf: vault.appending(path: "sources/a.md")) == before)
    }

    @Test func listsNotesNotOnTheDeviceAsDownloading() async throws {
        let vault = try makeTempVault()
        try write("Una ==parola==.", "sources/a.md", in: vault)
        try write("Una ==cosa==.", "sources/b.md", in: vault)
        let model = SourcesModel(icloud: FakeICloud(notDownloaded: ["b.md"]),
                                 retryDelay: .milliseconds(1), maximumRetries: 2)
        await model.refresh(vault: vault)
        #expect(model.sources.map(\.state) == [.ready, .downloading])
        #expect(model.sources[1].highlights.isEmpty)
    }

    @Test func forgettingClearsTheSources() async throws {
        let vault = try makeTempVault()
        try write("Una ==parola==.", "sources/a.md", in: vault)
        let model = SourcesModel(icloud: FakeICloud())
        await model.refresh(vault: vault)
        model.forget()
        #expect(model.sources.isEmpty)
        #expect(model.state == .idle)
    }
}

struct ObsidianLinkTests {
    @Test func buildsAnAddressWithTheNameOnly() {
        let url = ObsidianLink.url(vault: "My Vault", notePath: "sources/Un titolo è bello.md")
        #expect(url?.absoluteString == "obsidian://open?vault=My%20Vault&file=Un%20titolo%20%C3%A8%20bello")
    }

    @Test func usesComposedAccentedLetters() {
        let decomposed = "sources/baccala\u{300}.md"
        let url = ObsidianLink.url(vault: "Vault", notePath: decomposed)
        #expect(url?.absoluteString == "obsidian://open?vault=Vault&file=baccal%C3%A0")
    }
}
