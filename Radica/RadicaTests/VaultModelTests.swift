import Foundation
import Testing
@testable import Radica

private final class MemoryBookmarkStore: BookmarkStore {
    var data: Data?
    func load() -> Data? { data }
    func save(_ data: Data) { self.data = data }
    func clear() { data = nil }
}

@MainActor
struct VaultModelTests {
    @Test func startsWithNoVault() {
        let model = VaultModel(bookmarks: MemoryBookmarkStore())
        model.reopen()
        #expect(model.state == .none)
    }

    @Test func choosingAVaultOpensItAndListsItsNotes() async throws {
        let vault = try makeTempVault()
        try VaultFiles.create("x", at: vault.appending(path: "a.md"))
        let model = VaultModel(bookmarks: MemoryBookmarkStore())
        model.choose(vault)
        #expect(model.state == .open(vault))
        await model.refresh()
        #expect(model.notes.map(\.path) == ["a.md"])
    }

    @Test func reopensTheSavedVaultWithoutAsking() throws {
        let store = MemoryBookmarkStore()
        let vault = try makeTempVault()
        VaultModel(bookmarks: store).choose(vault)
        let relaunched = VaultModel(bookmarks: store)
        relaunched.reopen()
        guard case .open(let url) = relaunched.state else {
            Issue.record("expected an open vault, got \(relaunched.state)")
            return
        }
        #expect(url.resolvingSymlinksInPath() == vault.resolvingSymlinksInPath())
    }

    @Test func forgettingTheVaultClearsIt() throws {
        let store = MemoryBookmarkStore()
        let model = VaultModel(bookmarks: store)
        model.choose(try makeTempVault())
        model.forget()
        #expect(model.state == .none)
        #expect(model.notes.isEmpty)
        let relaunched = VaultModel(bookmarks: store)
        relaunched.reopen()
        #expect(relaunched.state == .none)
    }

    @Test func saysSoWhenTheSavedVaultIsGone() throws {
        let store = MemoryBookmarkStore()
        let vault = try makeTempVault()
        VaultModel(bookmarks: store).choose(vault)
        try FileManager.default.removeItem(at: vault)
        let relaunched = VaultModel(bookmarks: store)
        relaunched.reopen()
        guard case .unavailable(let reason) = relaunched.state else {
            Issue.record("expected unavailable, got \(relaunched.state)")
            return
        }
        #expect(!reason.isEmpty)
    }

    @Test func ignoresAListingThatFinishesAfterTheVaultWasForgotten() async throws {
        let vault = try makeTempVault()
        try VaultFiles.create("x", at: vault.appending(path: "a.md"))
        let model = VaultModel(bookmarks: MemoryBookmarkStore())
        model.choose(vault)
        let listing = Task { await model.refresh() }
        await Task.yield()
        model.forget()
        await listing.value
        #expect(model.notes.isEmpty)
        #expect(model.state == .none)
    }

    @Test func ignoresAListingOfTheVaultThatWasReplaced() async throws {
        let first = try makeTempVault()
        try VaultFiles.create("x", at: first.appending(path: "first.md"))
        let second = try makeTempVault()
        try VaultFiles.create("x", at: second.appending(path: "second.md"))
        let model = VaultModel(bookmarks: MemoryBookmarkStore())
        model.choose(first)
        let listing = Task { await model.refresh() }
        await Task.yield()
        model.choose(second)
        await listing.value
        #expect(model.notes.isEmpty || model.notes.map(\.path) == ["second.md"])
        await model.refresh()
        #expect(model.notes.map(\.path) == ["second.md"])
    }

    @Test func createsANoteWithoutReplacingOthers() async throws {
        let vault = try makeTempVault()
        try VaultFiles.create("keep", at: vault.appending(path: "a.md"))
        let model = VaultModel(bookmarks: MemoryBookmarkStore())
        model.choose(vault)
        await model.createNote()
        #expect(model.notes.count == 2)
        #expect(try VaultFiles.read(vault.appending(path: "a.md")) == "keep")
    }
}
