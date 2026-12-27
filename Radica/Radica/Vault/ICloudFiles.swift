import Foundation

/// What the app needs from iCloud, behind an interface so tests can fake it.
protocol ICloudFiles {
    /// True when the note is on this device. A file that is not in iCloud counts as downloaded.
    func isDownloaded(_ url: URL) -> Bool
    func requestDownload(of url: URL) throws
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
}
