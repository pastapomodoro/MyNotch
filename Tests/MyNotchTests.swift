// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// The pages MyNotch adds to the island.
enum MyNotchTests {
    static func run(_ suite: TestSuite) {
        ledCommands(suite)
        screenshotFolder(suite)
        screenshotItems(suite)
        modules(suite)
    }

    private static func ledCommands(_ suite: TestSuite) {
        suite.expect(LEDStripSupport.colorCommand(red: 1, green: 0.5, blue: 0, level: 1)
                     == [0x7e, 0x00, 0x05, 0x03, 0xff, 0x80, 0x00, 0x00, 0xef], "a color is framed for the controller")
        suite.expect(LEDStripSupport.colorCommand(red: 1, green: 0, blue: 1, level: 0.5)[4...6] == [0x80, 0x00, 0x80],
                     "brightness scales every component")
        suite.expect(LEDStripSupport.colorCommand(red: 1, green: 1, blue: 1, level: 0)[4...6] == [0, 0, 0], "off is black")
        suite.expect(LEDStripSupport.colorCommand(red: 1.2, green: -0.1, blue: 0, level: 1)[4...6] == [0xff, 0, 0],
                     "components outside the gamut are clamped")

        for name in ["ELK-BLEDOM", "elk-bulb", "MELK-OA10", "My BLEDOM strip"] {
            suite.expect(LEDStripSupport.isStrip(named: name), "\(name) is a supported strip")
        }
        for name in ["", "AirPods Pro", "Desk LED"] {
            suite.expect(!LEDStripSupport.isStrip(named: name), "\"\(name)\" is left alone")
        }

        suite.expect(LEDStripSupport.hueCell(dx: 1, dy: 0) == 0 && LEDStripSupport.hueCell(dx: 0, dy: 1) == 9
                     && LEDStripSupport.hueCell(dx: -1, dy: 0) == 18 && LEDStripSupport.hueCell(dx: 0, dy: -1) == 27,
                     "the dial reads a quarter turn every nine cells")
        suite.expect(LEDStripSupport.hueCell(dx: 1, dy: -0.01) == 0, "the last half cell wraps to the first")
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
        suite.expect(NotchModule.watch.symbol == "eye" && NotchModule.led.symbol == "lightbulb.fill",
                     "LED is a page beside Watch, not in its place")
    }
}
