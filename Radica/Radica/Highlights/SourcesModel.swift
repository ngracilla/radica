import Foundation
import Observation

/// The sources in the vault and their highlights.
@MainActor @Observable
final class SourcesModel {
    enum State: Equatable {
        case idle
        case noSourcesFolder
        case ready
    }

    private(set) var state = State.idle
    private(set) var sources: [Source] = []

    private let icloud: ICloudFiles
    private let retryDelay: Duration
    private let maximumRetries: Int
    private var scanning: URL?

    init(icloud: ICloudFiles = SystemICloudFiles(), retryDelay: Duration = .seconds(2), maximumRetries: Int = 10) {
        self.icloud = icloud
        self.retryDelay = retryDelay
        self.maximumRetries = maximumRetries
    }

    /// Scans the vault. Notes that are not on the device are requested and checked again shortly after.
    func refresh(vault: URL) async {
        scanning = vault
        var retries = 0
        while await scan(vault), retries < maximumRetries, !Task.isCancelled {
            retries += 1
            try? await Task.sleep(for: retryDelay)
        }
    }

    func forget() {
        scanning = nil
        state = .idle
        sources = []
    }

    /// One pass over the sources; true when some are still downloading.
    private func scan(_ vault: URL) async -> Bool {
        let found = await Task.detached { SourceScanner.notes(in: vault) }.value
        guard scanning == vault else { return false }
        guard let notes = found else {
            state = .noSourcesFolder
            sources = []
            return false
        }
        var ready: [VaultNote] = []
        var waiting: [Source] = []
        for note in notes {
            if icloud.isDownloaded(note.url) {
                ready.append(note)
            } else {
                try? icloud.requestDownload(of: note.url)
                waiting.append(Source(note: note, highlights: [], state: .downloading))
            }
        }
        let read = await Task.detached { SourceScanner.read(ready) }.value
        // The vault may have been forgotten or replaced while the notes were being read.
        guard scanning == vault else { return false }
        sources = (read + waiting).sorted { $0.note.path.localizedStandardCompare($1.note.path) == .orderedAscending }
        state = .ready
        return !waiting.isEmpty
    }
}
