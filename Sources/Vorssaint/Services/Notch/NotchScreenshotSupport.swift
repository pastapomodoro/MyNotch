// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// One file in the folder macOS saves screenshots to.
struct NotchScreenshotItem: Identifiable, Equatable {
    let url: URL
    let date: Date
    var id: URL { url }
    var name: String { url.deletingPathExtension().lastPathComponent }
    var isMovie: Bool { NotchScreenshotSupport.movieExtensions.contains(url.pathExtension.lowercased()) }
}

/// Finds the screenshot folder and lists what is in it.
enum NotchScreenshotSupport {
    static let limit = 60
    static let movieExtensions: Set<String> = ["mov", "mp4", "m4v"]
    private static let imageExtensions: Set<String> = ["png", "jpg", "jpeg", "heic", "tiff", "tif", "gif", "pdf"]

    /// The folder chosen in macOS (`com.apple.screencapture location`), or the
    /// Desktop when there is none or it no longer exists, as macOS does.
    static func folder(location: String?, desktop: URL) -> URL {
        guard let location, !location.isEmpty else { return desktop }
        let url = URL(fileURLWithPath: (location as NSString).expandingTildeInPath, isDirectory: true)
        var isDirectory: ObjCBool = false
        let exists = FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory)
        return exists && isDirectory.boolValue ? url : desktop
    }

    /// The newest images and recordings in a folder, newest first.
    static func items(in folder: URL, limit: Int = limit) -> [NotchScreenshotItem] {
        let keys: Set<URLResourceKey> = [.creationDateKey, .contentModificationDateKey, .isRegularFileKey]
        let urls = (try? FileManager.default.contentsOfDirectory(
            at: folder, includingPropertiesForKeys: Array(keys), options: .skipsHiddenFiles)) ?? []
        let items = urls.compactMap { url -> NotchScreenshotItem? in
            let type = url.pathExtension.lowercased()
            guard imageExtensions.contains(type) || movieExtensions.contains(type),
                  let values = try? url.resourceValues(forKeys: keys), values.isRegularFile == true else { return nil }
            return NotchScreenshotItem(url: url, date: values.creationDate ?? values.contentModificationDate ?? .distantPast)
        }
        return Array(items.sorted { $0.date > $1.date }.prefix(limit))
    }
}
