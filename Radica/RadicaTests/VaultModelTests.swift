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

    @Test func choosingAVaultOpensIt() throws {
        let vault = try makeTempVault()
        let model = VaultModel(bookmarks: MemoryBookmarkStore())
        model.choose(vault)
        #expect(model.state == .open(vault))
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
}
