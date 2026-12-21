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
    private var latestScan = 0

    init(icloud: ICloudFiles = SystemICloudFiles(), retryDelay: Duration = .seconds(2), maximumRetries: Int = 10) {
        self.icloud = icloud
        self.retryDelay = retryDelay
        self.maximumRetries = maximumRetries
    }

    /// Scans the vault. Notes that are not on the device are requested and checked again shortly after.
    func refresh(vault: URL) async {
        scanning = vault
        // A newer refresh makes this one stop, so an older scan cannot overwrite fresher results.
        latestScan += 1
        let scan = latestScan
        var retries = 0
        while await self.scan(vault, number: scan), retries < maximumRetries, !Task.isCancelled, scan == latestScan {
            retries += 1
            try? await Task.sleep(for: retryDelay)
        }
    }

    func forget() {
        scanning = nil
        latestScan += 1
        state = .idle
        sources = []
    }

    /// One pass over the sources; true when some are still downloading.
    private func scan(_ vault: URL, number: Int) async -> Bool {
        let found = await Task.detached { SourceScanner.notes(in: vault) }.value
        guard scanning == vault, number == latestScan else { return false }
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
        guard scanning == vault, number == latestScan else { return false }
        sources = Self.sorted(read + waiting)
        state = .ready

        // Processing writes only after a quiet period, and the highlights above are already listed.
        let needing = read.filter(\.needsProcessing).map(\.note)
        let renewing = SourceProcessing.notesNeedingNewID(in: read).map(\.note)
        if !needing.isEmpty || !renewing.isEmpty {
            let wrote = await Task.detached { SourceProcessor.processAll(needing, renewing: renewing) }.value
            guard scanning == vault, number == latestScan else { return false }
            if wrote {
                let again = await Task.detached { SourceScanner.read(ready) }.value
                guard scanning == vault, number == latestScan else { return false }
                sources = Self.sorted(again + waiting)
            }
        }
        return !waiting.isEmpty
    }

    private static func sorted(_ sources: [Source]) -> [Source] {
        sources.sorted { $0.note.path.localizedStandardCompare($1.note.path) == .orderedAscending }
    }
}
