import Foundation
import Observation

/// One open note: its text on screen, and how it is kept in step with the file.
@MainActor @Observable
final class NoteEditing {
    enum Phase: Equatable {
        case loading
        case downloading
        case ready
        case failed
    }

    let url: URL
    var text = ""
    private(set) var phase = Phase.loading
    private(set) var message = ""
    /// Notes made beside this one during this session.
    private(set) var keptCopies: [URL] = []
    /// What the file held when it was last loaded or saved.
    private var loaded: String?

    private let icloud: ICloudFiles
    private let pollInterval: Duration
    private let downloadTimeout: Duration

    init(
        url: URL,
        icloud: ICloudFiles = SystemICloudFiles(),
        pollInterval: Duration = .milliseconds(500),
        downloadTimeout: Duration = .seconds(60)
    ) {
        self.url = url
        self.icloud = icloud
        self.pollInterval = pollInterval
        self.downloadTimeout = downloadTimeout
    }

    var hasUnsavedChanges: Bool { loaded.map { $0 != text } ?? false }

    /// Reads the note. A note that is not on the device is requested and waited for.
    func load() async {
        phase = .loading
        if !icloud.isDownloaded(url) {
            do { try icloud.requestDownload(of: url) } catch {
                fail("Could not download the note: \(error.localizedDescription)")
                return
            }
            phase = .downloading
            message = "Downloading from iCloud…"
            var waited = Duration.zero
            while !icloud.isDownloaded(url) {
                if waited >= downloadTimeout || Task.isCancelled {
                    fail("The note is still downloading. Open it again in a moment.")
                    return
                }
                try? await Task.sleep(for: pollInterval)
                waited += pollInterval
            }
        }
        do {
            let content = try VaultFiles.read(url)
            text = content
            loaded = content
            phase = .ready
            message = ""
            keepConflictVersions()
        } catch {
            fail("Could not read the note: \(error.localizedDescription)")
        }
    }

    /// Call when the app returns to the foreground. Shows Obsidian's edits, but never replaces unsaved text.
    func checkForOutsideChanges() {
        guard phase == .ready, let loaded else { return }
        do {
            let onDisk = try VaultFiles.read(url)
            guard onDisk != loaded else { return }
            if text == loaded {
                text = onDisk
                self.loaded = onDisk
                message = "Updated: the note changed outside Radica."
            } else {
                message = "The note changed outside Radica. Your unsaved text is kept; saving keeps both versions."
            }
        } catch {
            message = "Could not check the note: \(error.localizedDescription)"
        }
    }

    func save() {
        guard phase == .ready, let loaded else { return }
        do {
            switch try VaultFiles.save(text, to: url, loaded: loaded) {
            case .saved:
                self.loaded = text
                message = "Saved."
            case .keptBoth(let copy):
                keptCopies.append(copy)
                let onDisk = try VaultFiles.read(url)
                text = onDisk
                self.loaded = onDisk
                message = "The note had changed. Your text is saved as \(copy.lastPathComponent)."
            }
        } catch {
            message = "Could not save: \(error.localizedDescription)"
        }
    }

    func setProperty(_ key: String, to value: String) {
        guard phase == .ready else { return }
        text = VaultFiles.settingProperty(key, to: value, in: text)
    }

    private func keepConflictVersions() {
        let versions = icloud.conflictTexts(of: url)
        guard !versions.isEmpty else { return }
        var copies: [URL] = []
        do {
            for version in versions {
                let copy = VaultFiles.copyURL(beside: url, label: "iCloud copy")
                try VaultFiles.create(version, at: copy)
                copies.append(copy)
            }
            icloud.markConflictsResolved(of: url)
            keptCopies += copies
            message = "iCloud had set aside \(versions.count) other version\(versions.count == 1 ? "" : "s"). Saved as \(copies.map(\.lastPathComponent).joined(separator: ", "))."
        } catch {
            message = "iCloud has other versions of this note and they could not be saved: \(error.localizedDescription)"
        }
    }

    private func fail(_ message: String) {
        phase = .failed
        self.message = message
    }
}
