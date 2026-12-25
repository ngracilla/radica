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

/// Writes a note and makes it look as if it was last changed `age` seconds ago.
@discardableResult
private func write(_ text: String, _ path: String, in vault: URL, age: TimeInterval = 3600) throws -> URL {
    let url = vault.appending(path: path)
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try text.write(to: url, atomically: true, encoding: .utf8)
    try FileManager.default.setAttributes([.modificationDate: Date().addingTimeInterval(-age)], ofItemAtPath: url.path)
    return url
}

private func allFiles(_ vault: URL) -> [String] {
    VaultFiles.notes(in: vault).map(\.path)
}

@MainActor
struct SourceProcessorTests {
    private let note = "---\ntitle: x\n---\nUna ==parola== qui.\n"

    @Test func aQuietNoteIsProcessedOnScan() async throws {
        let vault = try makeTempVault()
        let url = try write(note, "sources/a.md", in: vault)
        let model = SourcesModel(icloud: FakeICloud())
        await model.refresh(vault: vault)
        let text = try String(contentsOf: url, encoding: .utf8)
        #expect(SourceProcessing.property("radica_source_id", in: text) != nil)
        #expect(text.contains("qui. ^"))
        #expect(model.sources.first?.isProcessed == true)
        #expect(model.sources.first?.highlights.first?.blockID != nil)
    }

    @Test func aNoteChangedAMomentAgoIsListedButNotWritten() async throws {
        let vault = try makeTempVault()
        let url = try write(note, "sources/a.md", in: vault, age: 60)
        let before = try Data(contentsOf: url)
        let model = SourcesModel(icloud: FakeICloud())
        await model.refresh(vault: vault)
        #expect(model.sources.first?.highlights.map(\.text) == ["parola"])
        #expect(try Data(contentsOf: url) == before)
        #expect(model.sources.first?.needsProcessing == true)
    }

    @Test func aNoteNotOnTheDeviceIsNotWritten() async throws {
        let vault = try makeTempVault()
        let url = try write(note, "sources/a.md", in: vault)
        let before = try Data(contentsOf: url)
        let model = SourcesModel(icloud: FakeICloud(notDownloaded: ["a.md"]),
                                 retryDelay: .milliseconds(1), maximumRetries: 1)
        await model.refresh(vault: vault)
        #expect(model.sources.first?.state == .downloading)
        #expect(try Data(contentsOf: url) == before)
    }

    @Test func nothingOutsideSourcesIsTouchedAndNoFileIsAdded() async throws {
        let vault = try makeTempVault()
        let other = try write(note, "other/b.md", in: vault)
        try write(note, "sources/a.md", in: vault)
        let before = try Data(contentsOf: other)
        let model = SourcesModel(icloud: FakeICloud())
        await model.refresh(vault: vault)
        #expect(try Data(contentsOf: other) == before)
        #expect(allFiles(vault) == ["other/b.md", "sources/a.md"])
    }

    @Test func aNoteWithOnlyAListHighlightIsLeftUnchanged() async throws {
        let vault = try makeTempVault()
        let url = try write("- elemento ==parola==\n", "sources/a.md", in: vault)
        let before = try Data(contentsOf: url)
        let model = SourcesModel(icloud: FakeICloud())
        await model.refresh(vault: vault)
        #expect(model.sources.first?.highlights.count == 1)
        #expect(try Data(contentsOf: url) == before)
    }

    @Test func aNoteThatChangedBeforeSavingIsNotOverwrittenAndNoCopyIsMade() throws {
        let vault = try makeTempVault()
        let url = try write("nuovo testo", "sources/a.md", in: vault)
        let wrote = try VaultFiles.replace("elaborato", at: url, ifStill: "vecchio testo")
        #expect(wrote == false)
        #expect(try String(contentsOf: url, encoding: .utf8) == "nuovo testo")
        #expect(allFiles(vault) == ["sources/a.md"])
    }

    @Test func aCopiedNoteGetsItsOwnId() async throws {
        let vault = try makeTempVault()
        let text = "---\nradica_source_id: same\nradica_processed: 2026-12-21T10:00:00+01:00\n---\nUna ==parola== qui. ^k1\n"
        try write(text, "sources/a.md", in: vault)
        try write(text, "sources/a copy.md", in: vault)
        let model = SourcesModel(icloud: FakeICloud())
        await model.refresh(vault: vault)
        let ids = Set(model.sources.compactMap(\.sourceID))
        #expect(ids.count == 2)
        #expect(ids.contains("same"))
    }

    @Test func aCopiedPairWithTheOldNameEndsWithTwoIds() async throws {
        let vault = try makeTempVault()
        let text = "---\nradica_id: same\nradica_processed: 2026-12-21T10:00:00+01:00\n---\nUna ==parola== qui. ^k1\n"
        let first = try write(text, "sources/a.md", in: vault)
        let second = try write(text, "sources/b.md", in: vault)
        let model = SourcesModel(icloud: FakeICloud())
        await model.refresh(vault: vault)
        #expect(try String(contentsOf: first, encoding: .utf8) == text.replacingOccurrences(of: "radica_id", with: "radica_source_id"))
        let copy = try String(contentsOf: second, encoding: .utf8)
        #expect(SourceProcessing.property("radica_id", in: copy) == nil)
        #expect(SourceProcessing.property("radica_source_id", in: copy) != "same")
        #expect(Set(model.sources.compactMap(\.sourceID)).count == 2)
    }

    @Test func removingThePropertiesByHandLeadsToProcessingAgain() async throws {
        let vault = try makeTempVault()
        let url = try write(note, "sources/a.md", in: vault)
        let model = SourcesModel(icloud: FakeICloud())
        await model.refresh(vault: vault)
        // The user deletes Radica's additions in Obsidian.
        try note.write(to: url, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.modificationDate: Date().addingTimeInterval(-3600)], ofItemAtPath: url.path)
        await model.refresh(vault: vault)
        #expect(model.sources.first?.highlights.map(\.text) == ["parola"])
        #expect(model.sources.first?.isProcessed == true)
        #expect(try String(contentsOf: url, encoding: .utf8).contains("qui. ^"))
    }
}

struct ObsidianBlockLinkTests {
    @Test func anAddressNamesTheBlock() {
        let url = ObsidianLink.url(vault: "radica", notePath: "sources/linktest.md", blockID: "test1")
        #expect(url?.absoluteString == "obsidian://open?vault=radica&file=linktest%23%5Etest1")
    }

    @Test func withoutABlockIdTheNoteOpens() {
        let url = ObsidianLink.url(vault: "radica", notePath: "sources/linktest.md", blockID: nil)
        #expect(url?.absoluteString == "obsidian://open?vault=radica&file=linktest")
    }
}
