// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import Combine
import Foundation
import QuickLookThumbnailing

/// Watches the system screenshot folder (System Settings ▸ Screenshot
/// "Save to", stored as `com.apple.screencapture location`) and lists its
/// captures newest first for the island's Screenshots page.
final class NotchScreenshotFolderService: ObservableObject {
    static let shared = NotchScreenshotFolderService()

    @Published private(set) var items: [NotchScreenshotItem] = []
    @Published private(set) var folderURL: URL = NotchScreenshotFolderService.resolveFolder()

    private let queue = DispatchQueue(label: "com.vorssaint.notch.screenshots", qos: .utility)
    private var source: DispatchSourceFileSystemObject?
    private var watchedPath: String?
    private let thumbnails = NSCache<NSURL, NSImage>()

    private init() { thumbnails.countLimit = NotchScreenshotSupport.limit * 2 }

    private static func resolveFolder() -> URL {
        NotchScreenshotSupport.folder(
            location: UserDefaults(suiteName: "com.apple.screencapture")?.string(forKey: "location"),
            desktop: FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Desktop", isDirectory: true))
    }

    /// Starts (or retargets) the folder watch and reloads the list.
    func start() {
        let folder = Self.resolveFolder()
        if folder != folderURL { folderURL = folder }
        if watchedPath != folder.path { watch(folder) }
        reload()
    }

    func reload() {
        let folder = folderURL
        queue.async { [weak self] in
            let list = NotchScreenshotSupport.items(in: folder)
            DispatchQueue.main.async {
                guard let self, self.folderURL == folder, self.items != list else { return }
                self.items = list
            }
        }
    }

    private func watch(_ folder: URL) {
        source?.cancel()
        source = nil
        watchedPath = folder.path
        let fd = Darwin.open(folder.path, O_EVTONLY)
        guard fd >= 0 else { return }
        let source = DispatchSource.makeFileSystemObjectSource(fileDescriptor: fd, eventMask: [.write, .rename, .delete], queue: queue)
        source.setEventHandler { [weak self, weak source] in
            let folderMoved = source.map { !$0.data.isDisjoint(with: [.rename, .delete]) } ?? false
            // A screenshot is written in a moment; let it settle before listing.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                guard let self else { return }
                if folderMoved {
                    // The descriptor still follows the old folder: watch the path again.
                    self.watchedPath = nil
                    self.start()
                } else {
                    self.reload()
                }
            }
        }
        source.setCancelHandler { close(fd) }
        source.resume()
        self.source = source
    }

    // MARK: - Thumbnails

    func cachedThumbnail(for url: URL) -> NSImage? { thumbnails.object(forKey: url as NSURL) }

    func thumbnail(for url: URL, side: CGFloat, completion: @escaping (NSImage?) -> Void) {
        if let image = cachedThumbnail(for: url) { completion(image); return }
        let scale = NSScreen.main?.backingScaleFactor ?? 2
        let request = QLThumbnailGenerator.Request(fileAt: url, size: CGSize(width: side, height: side),
                                                   scale: scale, representationTypes: .thumbnail)
        QLThumbnailGenerator.shared.generateBestRepresentation(for: request) { [weak self] rep, _ in
            let image = rep?.nsImage
            if let image { self?.thumbnails.setObject(image, forKey: url as NSURL) }
            DispatchQueue.main.async { completion(image) }
        }
    }

    // MARK: - Actions

    func open(_ item: NotchScreenshotItem) {
        if !NSWorkspace.shared.open(item.url) { NSSound.beep() }
    }

    func reveal(_ item: NotchScreenshotItem) {
        NSWorkspace.shared.activateFileViewerSelecting([item.url])
    }

    func openFolder() {
        NSWorkspace.shared.open(folderURL)
    }

    func copy(_ item: NotchScreenshotItem) {
        let board = NSPasteboard.general
        board.clearContents()
        if !item.isMovie, let image = NSImage(contentsOf: item.url) {
            board.writeObjects([item.url as NSURL, image])
        } else {
            board.writeObjects([item.url as NSURL])
        }
    }

    func trash(_ item: NotchScreenshotItem) {
        NSWorkspace.shared.recycle([item.url]) { [weak self] _, error in
            if error != nil { NSSound.beep() }
            self?.thumbnails.removeObject(forKey: item.url as NSURL)
            self?.reload()
        }
    }
}
