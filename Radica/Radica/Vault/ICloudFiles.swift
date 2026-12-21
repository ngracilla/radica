import Foundation

/// A version of a note that iCloud has set aside because of a conflict.
struct ConflictVersion {
    /// The text of the version; nil when it could not be read.
    let text: String?
    /// What the implementation needs to find this exact version again.
    let token: Any
}

/// What the app needs from iCloud, behind an interface so tests can fake it.
protocol ICloudFiles {
    /// True when the note is on this device. A file that is not in iCloud counts as downloaded.
    func isDownloaded(_ url: URL) -> Bool
    func requestDownload(of url: URL) throws
    /// The versions iCloud has set aside for a note, each with its own identity.
    func conflictVersions(of url: URL) -> [ConflictVersion]
    /// Resolves and removes exactly these versions and no others. Call it only after their text is saved.
    func resolve(_ versions: [ConflictVersion], of url: URL)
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

    func conflictVersions(of url: URL) -> [ConflictVersion] {
        (NSFileVersion.unresolvedConflictVersionsOfItem(at: url) ?? []).map {
            ConflictVersion(text: try? String(contentsOf: $0.url, encoding: .utf8), token: $0)
        }
    }

    func resolve(_ versions: [ConflictVersion], of url: URL) {
        for version in versions.compactMap({ $0.token as? NSFileVersion }) {
            version.isResolved = true
            try? version.remove()
        }
    }
}
