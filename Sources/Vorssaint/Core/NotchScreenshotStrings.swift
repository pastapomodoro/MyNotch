// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// Words for the Screenshots page; Italian where the app speaks it.
enum NotchScreenshotStrings {
    private static var italian: Bool { L10n.shared.language.rawValue.lowercased().hasPrefix("it") }
    static var title: String { "Screenshots" }
    static var summary: String { italian ? "Gli ultimi screenshot della cartella in cui macOS li salva." : "The latest screenshots from the folder macOS saves them to." }
    static var empty: String { italian ? "Nessuno screenshot.\nPremi ⇧⌘4 per farne uno." : "No screenshots yet.\nPress ⇧⌘4 to take one." }
    static var open: String { italian ? "Apri" : "Open" }
    static var reveal: String { italian ? "Mostra nel Finder" : "Show in Finder" }
    static var copy: String { italian ? "Copia" : "Copy" }
    static var trash: String { italian ? "Sposta nel Cestino" : "Move to Trash" }
    static var openFolder: String { italian ? "Apri cartella" : "Open folder" }
}
