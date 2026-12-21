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
            let url = url
            let content = try await Task.detached { try VaultFiles.read(url) }.value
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
    func checkForOutsideChanges() async {
        guard phase == .ready, loaded != nil else { return }
        do {
            let url = url
            let onDisk = try await Task.detached { try VaultFiles.read(url) }.value
            // The note may have been loaded or saved while the file was being read.
            guard let loaded, onDisk != loaded else { return }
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

    func save() async {
        guard phase == .ready, let loaded else { return }
        let saving = text
        do {
            let url = url
            let result = try await Task.detached { try VaultFiles.save(saving, to: url, loaded: loaded) }.value
            switch result {
            case .saved:
                self.loaded = saving
                message = "Saved."
            case .keptBoth(let copy):
                keptCopies.append(copy)
                let onDisk = try await Task.detached { try VaultFiles.read(url) }.value
                // Text typed while saving stays on screen.
                if text == saving { text = onDisk }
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

    /// Saves each version iCloud set aside as a note, and resolves only the versions that were saved.
    private func keepConflictVersions() {
        let versions = icloud.conflictVersions(of: url)
        guard !versions.isEmpty else { return }
        var saved: [ConflictVersion] = []
        var copies: [URL] = []
        var failures = 0
        for version in versions {
            guard let text = version.text else {
                failures += 1
                continue
            }
            let copy = VaultFiles.copyURL(beside: url, label: "iCloud copy")
            do {
                try VaultFiles.create(text, at: copy)
                saved.append(version)
                copies.append(copy)
            } catch {
                failures += 1
            }
        }
        icloud.resolve(saved, of: url)
        keptCopies += copies
        var parts: [String] = []
        if !copies.isEmpty {
            parts.append("iCloud had set aside \(copies.count) other version\(copies.count == 1 ? "" : "s"). Saved as \(copies.map(\.lastPathComponent).joined(separator: ", ")).")
        }
        if failures > 0 {
            parts.append("\(failures) other version\(failures == 1 ? "" : "s") could not be saved and \(failures == 1 ? "is" : "are") still kept by iCloud.")
        }
        message = parts.joined(separator: " ")
    }

    private func fail(_ message: String) {
        phase = .failed
        self.message = message
    }
}
