import Foundation
import Observation

/// Where the chosen vault folder is remembered.
protocol BookmarkStore {
    func load() -> Data?
    func save(_ data: Data)
    func clear()
}

struct UserDefaultsBookmarkStore: BookmarkStore {
    private let key = "vaultBookmark"

    func load() -> Data? { UserDefaults.standard.data(forKey: key) }
    func save(_ data: Data) { UserDefaults.standard.set(data, forKey: key) }
    func clear() { UserDefaults.standard.removeObject(forKey: key) }
}

/// The chosen vault folder and its notes.
@MainActor @Observable
final class VaultModel {
    enum State: Equatable {
        case none
        case open(URL)
        /// The saved vault could not be opened; the text says why.
        case unavailable(String)
    }

    private(set) var state = State.none
    private(set) var notes: [VaultNote] = []
    private(set) var message = ""

    private let bookmarks: BookmarkStore
    private var scopedURL: URL?

    init(bookmarks: BookmarkStore = UserDefaultsBookmarkStore()) {
        self.bookmarks = bookmarks
    }

    var vaultURL: URL? {
        if case .open(let url) = state { url } else { nil }
    }

    /// Opens the vault saved earlier, if there is one.
    func reopen() {
        guard let data = bookmarks.load() else { return }
        do {
            var isStale = false
            let url = try URL(resolvingBookmarkData: data, bookmarkDataIsStale: &isStale)
            open(url, saveBookmark: isStale)
        } catch {
            state = .unavailable("The vault could not be opened: \(error.localizedDescription)")
        }
    }

    /// Opens a folder the user picked and remembers it.
    func choose(_ url: URL) {
        open(url, saveBookmark: true)
    }

    func forget() {
        release()
        bookmarks.clear()
        notes = []
        state = .none
        message = ""
    }

    func refresh() async {
        guard let url = vaultURL else { return }
        let found = await Task.detached { VaultFiles.notes(in: url) }.value
        // The vault may have been forgotten or replaced while the folder was being read.
        guard vaultURL == url else { return }
        notes = found
    }

    /// Creates an empty note at the top of the vault.
    func createNote() async {
        guard let vault = vaultURL else { return }
        let url = vault.appending(path: "New note \(VaultFiles.stamp()).md")
        do {
            try VaultFiles.create("---\ncreated_by: radica\n---\n", at: url)
            message = "Created \(url.lastPathComponent)."
        } catch {
            message = "Could not create a note: \(error.localizedDescription)"
        }
        await refresh()
    }

    private func open(_ url: URL, saveBookmark: Bool) {
        release()
        // A folder from the picker needs this; one that is not scoped (in tests) reports false.
        let scoped = url.startAccessingSecurityScopedResource()
        guard (try? url.checkResourceIsReachable()) == true else {
            if scoped { url.stopAccessingSecurityScopedResource() }
            state = .unavailable("The vault folder can no longer be opened. Choose it again.")
            return
        }
        if scoped { scopedURL = url }
        if saveBookmark {
            do { bookmarks.save(try url.bookmarkData()) } catch {
                message = "The vault is open but could not be remembered: \(error.localizedDescription)"
            }
        }
        state = .open(url)
        notes = []
    }

    private func release() {
        scopedURL?.stopAccessingSecurityScopedResource()
        scopedURL = nil
    }
}
