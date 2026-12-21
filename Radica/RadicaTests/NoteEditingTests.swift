import Foundation
import Testing
@testable import Radica

private final class FakeICloud: ICloudFiles {
    /// How many times `isDownloaded` says no before the file arrives.
    var checksUntilDownloaded = 0
    var downloadRequests = 0
    /// The versions iCloud has set aside; nil means one that cannot be read.
    var conflicts: [String?] = []
    private(set) var resolvedIndexes: Set<Int> = []

    func isDownloaded(_ url: URL) -> Bool {
        if checksUntilDownloaded > 0 {
            checksUntilDownloaded -= 1
            return false
        }
        return true
    }

    func requestDownload(of url: URL) throws { downloadRequests += 1 }
    func conflictVersions(of url: URL) -> [ConflictVersion] {
        conflicts.enumerated()
            .filter { !resolvedIndexes.contains($0.offset) }
            .map { ConflictVersion(text: $0.element, token: $0.offset) }
    }

    func resolve(_ versions: [ConflictVersion], of url: URL) {
        for version in versions { resolvedIndexes.insert(version.token as! Int) }
    }
}

@MainActor
struct NoteEditingTests {
    private func open(_ text: String, icloud: FakeICloud = FakeICloud()) async throws -> (NoteEditing, URL) {
        let url = try makeTempVault().appending(path: "note.md")
        try VaultFiles.create(text, at: url)
        let editing = NoteEditing(url: url, icloud: icloud, pollInterval: .milliseconds(1), downloadTimeout: .seconds(2))
        await editing.load()
        return (editing, url)
    }

    @Test func showsTheNoteTextUnchanged() async throws {
        let (editing, _) = try await open("---\nk: 1\n---\nbody\n")
        #expect(editing.phase == .ready)
        #expect(editing.text == "---\nk: 1\n---\nbody\n")
        #expect(!editing.hasUnsavedChanges)
    }

    @Test func showsObsidiansEditWhenThereIsNoUnsavedText() async throws {
        let (editing, url) = try await open("old")
        try "from obsidian".write(to: url, atomically: true, encoding: .utf8)
        await editing.checkForOutsideChanges()
        #expect(editing.text == "from obsidian")
        #expect(!editing.hasUnsavedChanges)
    }

    @Test func keepsUnsavedTextWhenTheNoteChangesOutside() async throws {
        let (editing, url) = try await open("old")
        editing.text = "from radica"
        try "from obsidian".write(to: url, atomically: true, encoding: .utf8)
        await editing.checkForOutsideChanges()
        #expect(editing.text == "from radica")
        #expect(editing.message.contains("unsaved text is kept"))
    }

    @Test func savesAnEdit() async throws {
        let (editing, url) = try await open("old")
        editing.text = "new"
        await editing.save()
        #expect(try VaultFiles.read(url) == "new")
        #expect(!editing.hasUnsavedChanges)
        #expect(editing.keptCopies.isEmpty)
    }

    @Test func keepsBothVersionsWhenSavingAfterAnOutsideEdit() async throws {
        let (editing, url) = try await open("old")
        editing.text = "from radica"
        try "from obsidian".write(to: url, atomically: true, encoding: .utf8)
        await editing.save()
        #expect(try VaultFiles.read(url) == "from obsidian")
        #expect(editing.text == "from obsidian")
        let copy = try #require(editing.keptCopies.first)
        #expect(try VaultFiles.read(copy) == "from radica")
        #expect(editing.message.contains(copy.lastPathComponent))
    }

    @Test func setsAFrontmatterProperty() async throws {
        let (editing, url) = try await open("body")
        editing.setProperty("k", to: "v")
        await editing.save()
        #expect(try VaultFiles.read(url) == "---\nk: v\n---\nbody")
    }

    @Test func requestsADownloadAndShowsTheTextOnceItArrives() async throws {
        let icloud = FakeICloud()
        icloud.checksUntilDownloaded = 3
        let (editing, _) = try await open("hello", icloud: icloud)
        #expect(icloud.downloadRequests == 1)
        #expect(editing.phase == .ready)
        #expect(editing.text == "hello")
    }

    @Test func saysSoWhenTheDownloadDoesNotArrive() async throws {
        let icloud = FakeICloud()
        icloud.checksUntilDownloaded = .max
        let url = try makeTempVault().appending(path: "note.md")
        try VaultFiles.create("hello", at: url)
        let editing = NoteEditing(url: url, icloud: icloud, pollInterval: .milliseconds(1), downloadTimeout: .milliseconds(20))
        await editing.load()
        #expect(editing.phase == .failed)
        #expect(editing.message.contains("still downloading"))
    }

    @Test func keepsVersionsSetAsideByICloudAsNotes() async throws {
        let icloud = FakeICloud()
        icloud.conflicts = ["version one", "version two"]
        let (editing, url) = try await open("current", icloud: icloud)
        #expect(icloud.resolvedIndexes == [0, 1])
        #expect(editing.keptCopies.count == 2)
        #expect(try VaultFiles.read(url) == "current")
        let texts = try editing.keptCopies.map { try VaultFiles.read($0) }.sorted()
        #expect(texts == ["version one", "version two"])
        #expect(editing.keptCopies.allSatisfy { $0.lastPathComponent.contains("iCloud copy") })
    }

    @Test func leavesTheNoteAloneWhenICloudHasNoOtherVersions() async throws {
        let icloud = FakeICloud()
        _ = try await open("current", icloud: icloud)
        #expect(icloud.resolvedIndexes.isEmpty)
    }

    @Test func leavesAVersionThatCannotBeReadWithICloud() async throws {
        let icloud = FakeICloud()
        icloud.conflicts = ["one", nil, "three"]
        let (editing, _) = try await open("current", icloud: icloud)
        #expect(icloud.resolvedIndexes == [0, 2])
        #expect(editing.keptCopies.count == 2)
        #expect(editing.message.contains("still kept by iCloud"))
    }

    @Test func doesNotResolveAVersionThatArrivedAfterItWasRead() async throws {
        let icloud = FakeICloud()
        icloud.conflicts = ["one"]
        let (editing, _) = try await open("current", icloud: icloud)
        icloud.conflicts.append("late")
        #expect(icloud.resolvedIndexes == [0])
        await editing.load()
        #expect(icloud.resolvedIndexes == [0, 1])
        #expect(editing.keptCopies.count == 2)
    }

    @Test func savesSeveralVersionsMadeAtTheSameTimeAsSeparateNotes() async throws {
        let icloud = FakeICloud()
        icloud.conflicts = (1...20).map { "version \($0)" }
        let (editing, _) = try await open("current", icloud: icloud)
        #expect(Set(editing.keptCopies).count == 20)
        #expect(icloud.resolvedIndexes.count == 20)
    }
}
