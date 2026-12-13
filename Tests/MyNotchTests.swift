// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// The pages MyNotch adds to the island.
enum MyNotchTests {
    static func run(_ suite: TestSuite) {
        screenshotFolder(suite)
        screenshotItems(suite)
        modules(suite)
    }

    private static func screenshotFolder(_ suite: TestSuite) {
        let desktop = URL(fileURLWithPath: "/desktop", isDirectory: true)
        func path(_ location: String?) -> String { NotchScreenshotSupport.folder(location: location, desktop: desktop).path }
        suite.expect(path(nil) == "/desktop" && path("") == "/desktop", "no chosen folder means the Desktop")
        suite.expect(path("/missing-\(UUID().uuidString)") == "/desktop", "a folder that is gone means the Desktop")
        suite.expect(path("~") == NSHomeDirectory(), "a tilde in the chosen folder is expanded")
    }

    private static func screenshotItems(_ suite: TestSuite) {
        let files = FileManager.default
        let folder = files.temporaryDirectory.appending(path: "mynotch-\(UUID().uuidString)")
        defer { try? files.removeItem(at: folder) }
        do {
            try files.createDirectory(at: folder.appending(path: "folder.png"), withIntermediateDirectories: true)
            for (age, name) in ["new.PNG", "clip.mov", "old.jpg", "notes.txt", ".hidden.png"].enumerated() {
                let url = folder.appending(path: name)
                try Data().write(to: url)
                try files.setAttributes([.creationDate: Date(timeIntervalSince1970: 1_000_000 - Double(age) * 60)],
                                        ofItemAtPath: url.path)
            }
        } catch {
            return suite.expect(false, "screenshot fixture: \(error)")
        }
        let items = NotchScreenshotSupport.items(in: folder)
        suite.expect(items.map(\.url.lastPathComponent) == ["new.PNG", "clip.mov", "old.jpg"],
                     "only visible images and recordings are listed, newest first")
        suite.expect(items.map(\.isMovie) == [false, true, false], "recordings are told apart from images")
        suite.expect(NotchScreenshotSupport.items(in: folder, limit: 1).map(\.name) == ["new"], "the limit keeps the newest")
        suite.expect(NotchScreenshotSupport.items(in: folder.appending(path: "missing")).isEmpty, "a missing folder lists nothing")
    }

    private static func modules(_ suite: TestSuite) {
        let keys = NotchModule.allCases.map(\.shortcutKey)
        suite.expect(Set(keys).count == keys.count, "every page keeps a shortcut key of its own")
    }
}
