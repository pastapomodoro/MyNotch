// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import CoreBluetooth
import SwiftUI

/// Drives a Bluetooth LED strip with an ELK-BLEDOM controller.
///
/// Bluetooth starts when the LED page first opens, so launching the app never
/// asks for the permission. The controller accepts one connection at a time;
/// a minute without commands releases it for the phone.
@MainActor
final class LEDStripController: NSObject, ObservableObject {
    static let shared = LEDStripController()

    enum Status: Equatable {
        case idle, unauthorized, bluetoothOff, searching, connecting, connected(String), notFound
    }

    @Published private(set) var status: Status = .idle
    @Published private(set) var isOn = true
    /// From 0 to 100.
    @Published private(set) var brightness: Double = 100
    @Published private(set) var hueCell = 0

    var color: Color { Self.color(forCell: hueCell) }

    private var central: CBCentralManager?
    private var peripheral: CBPeripheral?
    private var characteristic: CBCharacteristic?
    /// A change made before the strip was ready; sent once it connects.
    private var needsSend = false
    private var colorScheduled = false
    private var idleTimer: Timer?
    private var attemptTimer: Timer?

    /// Belongs to this Mac's Bluetooth, so it stays out of settings backups.
    private static let savedPeripheralKey = "ledStripPeripheralID"
    private static let attemptTimeout: TimeInterval = 12
    private static let idleTimeout: TimeInterval = 60
    private static let colorInterval: TimeInterval = 0.06

    static func color(forCell cell: Int) -> Color {
        Color(hue: Double(cell) / Double(LEDStripSupport.hueCells), saturation: 1, brightness: 1)
    }

    // MARK: - Commands

    func setPower(_ on: Bool) {
        isOn = on
        guard characteristic != nil else { return sendWhenConnected() }
        sendState()
    }

    func setHueCell(_ cell: Int) {
        hueCell = cell
        isOn = true
        scheduleColor()
    }

    func setBrightness(_ value: Double) {
        let wasOn = isOn
        brightness = max(0, min(100, value))
        if wasOn { scheduleColor() } else { setPower(true) }
    }

    // MARK: - Connection

    func connect() {
        guard let central else {
            // The connection continues in centralManagerDidUpdateState.
            central = CBCentralManager(delegate: self, queue: .main)
            return
        }
        guard central.state == .poweredOn else { return }
        switch status {
        case .searching, .connecting, .connected: return
        case .idle, .unauthorized, .bluetoothOff, .notFound: break
        }
        if let id = UserDefaults.standard.string(forKey: Self.savedPeripheralKey).flatMap(UUID.init(uuidString:)),
           let known = central.retrievePeripherals(withIdentifiers: [id]).first {
            // A connection request never expires by itself. If the remembered
            // strip is gone, look for another one.
            open(known) { [weak self] in self?.search() }
        } else {
            search()
        }
    }

    private func search() {
        status = .searching
        central?.scanForPeripherals(withServices: nil)
        startAttemptTimer { [weak self] in self?.endConnection(status: .notFound) }
    }

    private func open(_ found: CBPeripheral, onTimeout: @escaping @MainActor () -> Void) {
        central?.stopScan()
        peripheral = found
        found.delegate = self
        status = .connecting
        central?.connect(found)
        startAttemptTimer { [weak self] in
            self?.endConnection(status: .notFound)
            onTimeout()
        }
    }

    private func startAttemptTimer(_ expired: @escaping @MainActor () -> Void) {
        attemptTimer?.invalidate()
        attemptTimer = Timer.scheduledTimer(withTimeInterval: Self.attemptTimeout, repeats: false) { _ in
            MainActor.assumeIsolated { expired() }
        }
    }

    private func endConnection(status newStatus: Status) {
        attemptTimer?.invalidate()
        idleTimer?.invalidate()
        if central?.state == .poweredOn {
            central?.stopScan()
            if let peripheral { central?.cancelPeripheralConnection(peripheral) }
        }
        peripheral = nil
        characteristic = nil
        status = newStatus
    }

    private func didFindCharacteristic(_ found: CBCharacteristic, on owner: CBPeripheral) {
        guard characteristic == nil, peripheral === owner else { return }
        attemptTimer?.invalidate()
        characteristic = found
        status = .connected(owner.name ?? NotchLEDStrings.title)
        UserDefaults.standard.set(owner.identifier.uuidString, forKey: Self.savedPeripheralKey)
        if needsSend { sendState() } else { restartIdleTimer() }
    }

    // MARK: - Sending

    private func sendWhenConnected() {
        needsSend = true
        connect()
    }

    private func sendState() {
        needsSend = false
        if isOn { write(LEDStripSupport.powerOn) }
        sendColor()
    }

    /// Dragging produces dozens of values a second; the strip gets the latest
    /// one at a pace it keeps up with.
    private func scheduleColor() {
        guard characteristic != nil else { return sendWhenConnected() }
        guard !colorScheduled else { return }
        colorScheduled = true
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.colorInterval) { [weak self] in
            self?.colorScheduled = false
            self?.sendColor()
        }
    }

    private func sendColor() {
        let rgb = NSColor(color).usingColorSpace(.sRGB) ?? .red
        write(LEDStripSupport.colorCommand(red: rgb.redComponent, green: rgb.greenComponent, blue: rgb.blueComponent,
                                           level: isOn ? brightness / 100 : 0))
    }

    private func write(_ bytes: [UInt8]) {
        guard let peripheral, let characteristic else { return }
        peripheral.writeValue(Data(bytes), for: characteristic,
                              type: characteristic.properties.contains(.writeWithoutResponse) ? .withoutResponse : .withResponse)
        restartIdleTimer()
    }

    private func restartIdleTimer() {
        idleTimer?.invalidate()
        idleTimer = Timer.scheduledTimer(withTimeInterval: Self.idleTimeout, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.endConnection(status: .idle) }
        }
    }
}

// The central manager is created on the main queue, so every callback is on it.
extension LEDStripController: CBCentralManagerDelegate, CBPeripheralDelegate {
    nonisolated func centralManagerDidUpdateState(_ central: CBCentralManager) {
        let state = central.state
        MainActor.assumeIsolated {
            switch state {
            case .poweredOn: connect()
            case .unauthorized: endConnection(status: .unauthorized)
            case .poweredOff: endConnection(status: .bluetoothOff)
            default: endConnection(status: .idle)
            }
        }
    }

    nonisolated func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral,
                                    advertisementData: [String: Any], rssi RSSI: NSNumber) {
        let name = (advertisementData[CBAdvertisementDataLocalNameKey] as? String) ?? peripheral.name ?? ""
        MainActor.assumeIsolated {
            guard status == .searching, LEDStripSupport.isStrip(named: name) else { return }
            open(peripheral) {}
        }
    }

    nonisolated func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        peripheral.discoverServices(nil)
    }

    nonisolated func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        MainActor.assumeIsolated {
            guard self.peripheral === peripheral else { return }
            endConnection(status: .notFound)
        }
    }

    nonisolated func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral,
                                    error: Error?) {
        MainActor.assumeIsolated {
            guard self.peripheral === peripheral else { return }
            endConnection(status: .idle)
        }
    }

    nonisolated func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        for service in peripheral.services ?? [] { peripheral.discoverCharacteristics(nil, for: service) }
    }

    nonisolated func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService,
                                error: Error?) {
        let writable = service.characteristics?.first {
            LEDStripSupport.writeCharacteristics.contains($0.uuid.uuidString)
                && !$0.properties.isDisjoint(with: [.write, .writeWithoutResponse])
        }
        guard let writable else { return }
        MainActor.assumeIsolated { didFindCharacteristic(writable, on: peripheral) }
    }
}
