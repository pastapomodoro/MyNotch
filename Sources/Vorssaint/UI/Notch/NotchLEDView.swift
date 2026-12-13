// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import SwiftUI

/// The island's LED page: a hue dial with the power button at its center and a
/// segmented brightness meter, both drawn in the color the strip is showing.
struct NotchLEDView: View {
    let size: CGSize
    @ObservedObject private var led = LEDStripController.shared
    @ObservedObject private var l10n = L10n.shared
    @Environment(\.notchSettingsPreview) private var preview

    var body: some View {
        HStack(spacing: 16) {
            LEDHueDial(diameter: max(84, min(size.height - 8, 118)))
            LEDBrightnessMeter()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .notchBand(leading: { statusLabel })
        .onAppear { if !preview { led.connect() } }
    }

    private var statusLabel: some View {
        let ink = LEDStyle.ink(led)
        return HStack(spacing: 6) {
            Rectangle().fill(ink).frame(width: 6, height: 6).shadow(color: ink.opacity(0.8), radius: 3)
            Text(statusText).lineLimit(1).truncationMode(.tail)
            if led.status == .notFound {
                Button(NotchLEDStrings.retry) { led.connect() }
                    .buttonStyle(.plain)
                    .opacity(LEDStyle.secondary)
            }
        }
        .font(LEDStyle.label(11))
        .textCase(.uppercase)
        .tracking(1.6)
        .foregroundStyle(ink)
        .help(led.status == .notFound ? NotchLEDStrings.notFoundHelp : "")
    }

    private var statusText: String {
        switch led.status {
        case .connected(let name): return name
        case .searching: return NotchLEDStrings.searching
        case .connecting: return NotchLEDStrings.connecting
        case .notFound: return NotchLEDStrings.notFound
        case .unauthorized: return NotchLEDStrings.unauthorized
        case .bluetoothOff: return NotchLEDStrings.bluetoothOff
        case .idle: return NotchLEDStrings.title
        }
    }
}

/// One color in a few strengths, and condensed lettering.
private enum LEDStyle {
    static let secondary = 0.62, outline = 0.32, unlit = 0.18, well = 0.09
    private static let offInk = Color(red: 0.07, green: 0.84, blue: 0.80)

    /// The strip's own color, or cyan while it is off.
    @MainActor static func ink(_ led: LEDStripController) -> Color { led.isOn ? led.color : offInk }
    static func label(_ size: CGFloat) -> Font { .system(size: size, weight: .medium).width(.condensed) }
}

/// Broken outer arcs, a track of hue cells to tap or drag along, and a dark
/// face holding the power button.
private struct LEDHueDial: View {
    let diameter: CGFloat
    @ObservedObject private var led = LEDStripController.shared

    private var radius: CGFloat { diameter / 2 }
    private var arcWidth: CGFloat { max(2.5, diameter * 0.03) }
    private var trackOuter: CGFloat { radius - arcWidth - diameter * 0.035 }
    private var trackInner: CGFloat { trackOuter - diameter * 0.12 }
    private var faceRadius: CGFloat { trackInner - diameter * 0.075 }

    var body: some View {
        let ink = LEDStyle.ink(led)
        ZStack {
            ForEach(0..<4, id: \.self) { index in
                Circle()
                    .trim(from: CGFloat(index) * 0.25 + 0.012, to: CGFloat(index) * 0.25 + 0.238)
                    .stroke(ink, lineWidth: arcWidth)
                    .padding(arcWidth / 2)
                    .rotationEffect(.degrees(45))
            }
            ForEach(0..<LEDStripSupport.hueCells, id: \.self) { hueCell($0) }
            innerArc(ink)
        }
        .frame(width: diameter, height: diameter)
        .shadow(color: ink.opacity(led.isOn ? 0.45 : 0.2), radius: 4)
        // Only the track takes drags; the face below belongs to the button.
        .contentShape(LEDRing(outer: radius, inner: trackInner - 4), eoFill: true)
        .gesture(DragGesture(minimumDistance: 0).onChanged { value in
            let cell = LEDStripSupport.hueCell(dx: value.location.x - radius, dy: value.location.y - radius)
            if cell != led.hueCell || !led.isOn { led.setHueCell(cell) }
        })
        .accessibilityElement()
        .accessibilityLabel(NotchLEDStrings.color)
        .accessibilityValue("\(led.hueCell * 360 / LEDStripSupport.hueCells)°")
        .accessibilityAdjustableAction { direction in
            let count = LEDStripSupport.hueCells
            switch direction {
            case .increment: led.setHueCell((led.hueCell + 1) % count)
            case .decrement: led.setHueCell((led.hueCell + count - 1) % count)
            @unknown default: break
            }
        }
        .overlay { powerButton(ink) }
    }

    /// The chosen cell stands out of the track, lit and outlined.
    private func hueCell(_ index: Int) -> some View {
        let selected = index == led.hueCell
        let tone = LEDStripController.color(forCell: index)
        let shape = LEDRingCell(index: index, count: LEDStripSupport.hueCells,
                                outer: trackOuter + (selected ? diameter * 0.025 : 0),
                                inner: trackInner - (selected ? diameter * 0.02 : 0))
        return shape
            .fill(tone.opacity(selected ? (led.isOn ? 1 : 0.55) : (led.isOn ? 0.42 : 0.16)))
            .overlay { if selected { shape.stroke(.white.opacity(led.isOn ? 0.9 : 0.35), lineWidth: 1.5) } }
            .shadow(color: selected && led.isOn ? tone : .clear, radius: selected ? 6 : 0)
            .zIndex(selected ? 1 : 0)
    }

    private func innerArc(_ ink: Color) -> some View {
        let side = (faceRadius + diameter * 0.035) * 2
        return Circle()
            .trim(from: 0, to: 0.83)
            .stroke(ink.opacity(LEDStyle.secondary), lineWidth: max(1.5, diameter * 0.012))
            .frame(width: side, height: side)
            .rotationEffect(.degrees(-60))
    }

    private func powerButton(_ ink: Color) -> some View {
        let title = led.isOn ? NotchLEDStrings.turnOff : NotchLEDStrings.turnOn
        return Button { led.setPower(!led.isOn) } label: {
            ZStack {
                Circle().fill(RadialGradient(colors: [ink.opacity(led.isOn ? 0.42 : LEDStyle.unlit), ink.opacity(LEDStyle.well)],
                                             center: .center, startRadius: 0, endRadius: faceRadius))
                Circle().strokeBorder(ink.opacity(LEDStyle.outline), lineWidth: 1)
                Image(systemName: "power")
                    .font(.system(size: faceRadius * 0.5, weight: .semibold))
                    .foregroundStyle(ink.opacity(led.isOn ? 1 : LEDStyle.secondary))
                    .shadow(color: led.isOn ? ink : .clear, radius: 4)
            }
            .frame(width: faceRadius * 2, height: faceRadius * 2)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .help(title)
        .accessibilityLabel(title)
    }
}

/// Brightness counted in cells to tap or drag along.
private struct LEDBrightnessMeter: View {
    private static let cells = 20
    private static let step = 100 / Double(cells)
    @ObservedObject private var led = LEDStripController.shared

    var body: some View {
        let ink = LEDStyle.ink(led)
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 6) {
                HStack(spacing: 2) {
                    ForEach(0..<3, id: \.self) { _ in LEDChevron().fill(ink).frame(width: 7, height: 10) }
                }
                Text(NotchLEDStrings.brightness)
                    .font(LEDStyle.label(11)).textCase(.uppercase).tracking(1.8)
                    .foregroundStyle(ink.opacity(LEDStyle.secondary))
            }
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(led.isOn ? "\(Int(led.brightness.rounded()))" : NotchLEDStrings.off)
                    .font(LEDStyle.label(30).monospacedDigit())
                    .foregroundStyle(ink)
                    .shadow(color: ink.opacity(0.6), radius: 5)
                if led.isOn { Text("%").font(LEDStyle.label(13)).foregroundStyle(ink.opacity(LEDStyle.secondary)) }
            }
            meter(ink).frame(height: 14)
            LEDSlashes().fill(ink.opacity(LEDStyle.outline)).frame(height: 4)
        }
        .frame(maxWidth: 210)
        .accessibilityElement()
        .accessibilityLabel(NotchLEDStrings.brightness)
        .accessibilityValue(led.isOn ? "\(Int(led.brightness.rounded()))%" : NotchLEDStrings.off)
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: led.setBrightness(led.brightness + Self.step)
            case .decrement: led.setBrightness(max(Self.step, led.brightness - Self.step))
            @unknown default: break
            }
        }
    }

    private func meter(_ ink: Color) -> some View {
        let lit = led.isOn ? Int((led.brightness / Self.step).rounded()) : 0
        return GeometryReader { geometry in
            HStack(spacing: 2) {
                ForEach(0..<Self.cells, id: \.self) { index in
                    Rectangle()
                        .fill(ink.opacity(index < lit ? 1 : LEDStyle.unlit))
                        .shadow(color: index < lit ? ink.opacity(0.6) : .clear, radius: 3)
                }
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { value in
                let fraction = min(1, max(0, value.location.x / max(1, geometry.size.width)))
                led.setBrightness(max(1, (fraction * Double(Self.cells)).rounded(.up)) * Self.step)
            })
        }
    }
}

// MARK: - Shapes

/// One cell of the dial's track, with a small gap on each side.
private struct LEDRingCell: Shape {
    let index: Int, count: Int
    let outer: CGFloat, inner: CGFloat

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let span = 2 * Double.pi / Double(count), gap = 0.035
        let start = Angle(radians: (Double(index) - 0.5) * span + gap)
        let end = Angle(radians: (Double(index) + 0.5) * span - gap)
        var path = Path()
        path.addArc(center: center, radius: outer, startAngle: start, endAngle: end, clockwise: false)
        path.addArc(center: center, radius: inner, startAngle: end, endAngle: start, clockwise: true)
        path.closeSubpath()
        return path
    }
}

private struct LEDRing: Shape {
    let outer: CGFloat, inner: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        for radius in [outer, inner] {
            path.addEllipse(in: CGRect(x: rect.midX - radius, y: rect.midY - radius, width: radius * 2, height: radius * 2))
        }
        return path
    }
}

private struct LEDChevron: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.addLines([
                CGPoint(x: rect.minX, y: rect.minY),
                CGPoint(x: rect.minX + rect.width * 0.55, y: rect.minY),
                CGPoint(x: rect.maxX, y: rect.midY),
                CGPoint(x: rect.minX + rect.width * 0.55, y: rect.maxY),
                CGPoint(x: rect.minX, y: rect.maxY),
                CGPoint(x: rect.minX + rect.width * 0.45, y: rect.midY),
            ])
            path.closeSubpath()
        }
    }
}

private struct LEDSlashes: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            for x in stride(from: rect.minX, to: rect.maxX, by: 14) {
                path.addLines([
                    CGPoint(x: min(rect.maxX, x + rect.height), y: rect.minY),
                    CGPoint(x: min(rect.maxX, x + 10 + rect.height), y: rect.minY),
                    CGPoint(x: min(rect.maxX, x + 10), y: rect.maxY),
                    CGPoint(x: x, y: rect.maxY),
                ])
                path.closeSubpath()
            }
        }
    }
}
