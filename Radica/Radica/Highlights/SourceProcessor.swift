import Foundation

/// Writes processing into the notes of `sources`. It never writes a note that changed recently,
/// and never overwrites a change it can see.
nonisolated enum SourceProcessor {
    enum Outcome: Equatable, Sendable {
        case written
        case unchanged
        /// The note changed in the last few minutes; a later scan tries again.
        case tooRecent
        /// The note changed between reading and saving; nothing was written, and a later scan tries again.
        case changedMeanwhile
        case failed
    }

    static func modificationDate(of url: URL) -> Date? {
        var fresh = url
        fresh.removeAllCachedResourceValues()
        return try? fresh.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate
    }

    /// Processes one note. `renewSourceID` is for a copied note that shares an id with another.
    static func process(
        _ note: VaultNote,
        renewSourceID: Bool = false,
        now: Date = Date(),
        quietPeriod: TimeInterval = SourceProcessing.quietPeriod
    ) -> Outcome {
        guard let modified = modificationDate(of: note.url), now.timeIntervalSince(modified) >= quietPeriod else {
            return .tooRecent
        }
        guard let text = try? VaultFiles.read(note.url) else { return .failed }
        let processed = SourceProcessing.process(text, now: now, renewSourceID: renewSourceID)
        guard processed != text else { return .unchanged }
        do {
            return try VaultFiles.replace(processed, at: note.url, ifStill: text) ? .written : .changedMeanwhile
        } catch {
            return .failed
        }
    }

    /// Processes the notes that need it and gives the copied ones a new id. True when any note was written.
    static func processAll(_ notes: [VaultNote], renewing renewed: [VaultNote], now: Date = Date()) -> Bool {
        let renewedURLs = Set(renewed.map(\.url))
        var wrote = false
        for note in notes + renewed.filter({ renewedURL in !notes.contains { $0.url == renewedURL.url } }) {
            if process(note, renewSourceID: renewedURLs.contains(note.url), now: now) == .written { wrote = true }
        }
        return wrote
    }
}
