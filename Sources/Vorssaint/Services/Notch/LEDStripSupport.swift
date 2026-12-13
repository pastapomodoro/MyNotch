// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// The wire format of ELK-BLEDOM strip controllers (the LotusLantern app) and
/// the arithmetic behind the LED page. Free of Bluetooth and UI, so it is tested.
enum LEDStripSupport {
    /// How many hues the dial offers.
    static let hueCells = 36
    /// Characteristics these controllers take commands on, by firmware.
    static let writeCharacteristics: Set<String> = ["FFF3", "FFE1", "FFD9"]
    static let powerOn: [UInt8] = [0x7e, 0x00, 0x04, 0xf0, 0x00, 0x01, 0xff, 0x00, 0xef]

    static func isStrip(named name: String) -> Bool {
        let name = name.uppercased()
        return name.hasPrefix("ELK") || name.hasPrefix("MELK") || name.contains("BLEDOM")
    }

    /// Brightness is scaled into the color, and off is black: the color command
    /// is the one these controllers all honor. `level` runs from 0 to 1.
    static func colorCommand(red: Double, green: Double, blue: Double, level: Double) -> [UInt8] {
        func byte(_ component: Double) -> UInt8 {
            UInt8(max(0, min(255, (component * level * 255).rounded())))
        }
        return [0x7e, 0x00, 0x05, 0x03, byte(red), byte(green), byte(blue), 0x00, 0xef]
    }

    /// The dial cell under a point, measured from the dial's center.
    static func hueCell(dx: Double, dy: Double) -> Int {
        var turn = atan2(dy, dx) / (2 * .pi)
        if turn < 0 { turn += 1 }
        return Int((turn * Double(hueCells)).rounded()) % hueCells
    }
}
