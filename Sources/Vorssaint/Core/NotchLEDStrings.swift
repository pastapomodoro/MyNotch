// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// Words for the LED page; Italian where the app speaks it, English elsewhere.
enum NotchLEDStrings {
    private static var italian: Bool { L10n.shared.language.rawValue.lowercased().hasPrefix("it") }
    static var title: String { "LED" }
    static var summary: String { italian ? "Colore e luminosità di una striscia LED Bluetooth." : "Color and brightness of a Bluetooth LED strip." }
    static var searching: String { italian ? "Ricerca LED…" : "Looking for LEDs…" }
    static var connecting: String { italian ? "Collegamento…" : "Connecting…" }
    static var notFound: String { italian ? "LED non trovati" : "No LEDs found" }
    static var notFoundHelp: String { italian ? "La striscia accetta una sola connessione: chiudi l’app sul telefono e riprova." : "The strip accepts one connection at a time: close its phone app and try again." }
    static var retry: String { italian ? "Riprova" : "Retry" }
    static var unauthorized: String { italian ? "Consenti il Bluetooth" : "Allow Bluetooth" }
    static var bluetoothOff: String { italian ? "Bluetooth spento" : "Bluetooth is off" }
    static var brightness: String { italian ? "Luminosità" : "Brightness" }
    static var color: String { italian ? "Colore" : "Color" }
    static var off: String { italian ? "Spento" : "Off" }
    static var turnOn: String { italian ? "Accendi" : "Turn on" }
    static var turnOff: String { italian ? "Spegni" : "Turn off" }
}
