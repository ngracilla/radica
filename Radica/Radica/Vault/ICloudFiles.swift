import Foundation

/// What the app needs from iCloud, behind an interface so tests can fake it.
protocol ICloudFiles {
    /// True when the note is on this device. A file that is not in iCloud counts as downloaded.
    func isDownloaded(_ url: URL) -> Bool
    func requestDownload(of url: URL) throws
    /// The text of versions iCloud has set aside because of a conflict.
    func conflictTexts(of url: URL) -> [String]
    /// Tells iCloud the set-aside versions are dealt with. Call it only after their text is saved.
    func markConflictsResolved(of url: URL)
}

struct SystemICloudFiles: ICloudFiles {
    func isDownloaded(_ url: URL) -> Bool {
        var fresh = url
        fresh.removeAllCachedResourceValues()
        let status = try? fresh.resourceValues(forKeys: [.ubiquitousItemDownloadingStatusKey])
            .ubiquitousItemDownloadingStatus
        return status != .notDownloaded
    }

    func requestDownload(of url: URL) throws {
        try FileManager.default.startDownloadingUbiquitousItem(at: url)
    }

    func conflictTexts(of url: URL) -> [String] {
        (NSFileVersion.unresolvedConflictVersionsOfItem(at: url) ?? []).compactMap {
            try? String(contentsOf: $0.url, encoding: .utf8)
        }
    }

    func markConflictsResolved(of url: URL) {
        for version in NSFileVersion.unresolvedConflictVersionsOfItem(at: url) ?? [] {
            version.isResolved = true
        }
        try? NSFileVersion.removeOtherVersionsOfItem(at: url)
    }
}
