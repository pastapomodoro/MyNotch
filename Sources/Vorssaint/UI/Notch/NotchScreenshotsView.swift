// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import SwiftUI

/// The island's Screenshots page: the system screenshot folder as a rail of
/// thumbnails, newest first. Click opens, drag carries the file out, the
/// context menu copies, reveals or trashes it.
struct NotchScreenshotsView: View {
    let size: CGSize
    @ObservedObject private var folder = NotchScreenshotFolderService.shared
    @ObservedObject private var l10n = L10n.shared

    private var cardHeight: CGFloat { max(60, size.height - 4) }
    private var thumbHeight: CGFloat { max(40, cardHeight - 26) }
    private var cardWidth: CGFloat { (thumbHeight * 16 / 10).rounded() }

    var body: some View {
        Group {
            if folder.items.isEmpty {
                NotchEmptyView(symbol: "camera.viewfinder", message: NotchScreenshotStrings.empty)
            } else {
                ScrollView(.horizontal) {
                    LazyHStack(spacing: 10) {
                        ForEach(folder.items) { item in
                            NotchScreenshotCard(item: item, width: cardWidth, thumbHeight: thumbHeight)
                        }
                    }
                    .padding(.horizontal, 2)
                }
                .scrollIndicators(.never)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .notchBand(leading: { folderButton })
        .onAppear { folder.start() }
    }

    private var folderButton: some View {
        let name = FileManager.default.displayName(atPath: folder.folderURL.path)
        return Button(action: folder.openFolder) {
            HStack(spacing: 5) {
                Image(nsImage: NSWorkspace.shared.icon(forFile: folder.folderURL.path))
                    .resizable().frame(width: 16, height: 16)
                Text(name).lineLimit(1).truncationMode(.middle)
                Text("\(folder.items.count)").foregroundStyle(.white.opacity(0.45)).monospacedDigit()
            }
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(.white.opacity(0.85))
            .padding(.horizontal, 7)
            .frame(height: 28)
            .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        }
        .buttonStyle(NotchButtonStyle(cornerRadius: 9, lifts: false))
        .help(NotchScreenshotStrings.openFolder)
        .accessibilityLabel("\(NotchScreenshotStrings.openFolder): \(name)")
    }
}

private struct NotchScreenshotCard: View {
    let item: NotchScreenshotItem
    let width: CGFloat
    let thumbHeight: CGFloat
    @ObservedObject private var folder = NotchScreenshotFolderService.shared
    @State private var image: NSImage?
    @State private var failed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Button { folder.open(item) } label: {
                thumbnail
                    .frame(width: width, height: thumbHeight)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(.white.opacity(0.1), lineWidth: 1))
                    .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(NotchButtonStyle(cornerRadius: 12))
            .help(item.url.lastPathComponent)
            .onDrag { NSItemProvider(contentsOf: item.url) ?? NSItemProvider() }
            Text(item.date, format: .relative(presentation: .named))
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.white.opacity(0.55))
                .lineLimit(1)
                .frame(width: width, alignment: .leading)
        }
        .contextMenu {
            Button(NotchScreenshotStrings.open) { folder.open(item) }
            Button(NotchScreenshotStrings.copy) { folder.copy(item) }
            Button(NotchScreenshotStrings.reveal) { folder.reveal(item) }
            Divider()
            Button(NotchScreenshotStrings.trash, role: .destructive) { folder.trash(item) }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(item.name)
        .onAppear(perform: load)
        .onChange(of: item.url) { load() }
    }

    @ViewBuilder private var thumbnail: some View {
        ZStack {
            Color.white.opacity(0.06)
            if let image {
                Image(nsImage: image).resizable().aspectRatio(contentMode: .fill)
            } else if failed {
                Image(systemName: item.isMovie ? "film" : "photo").foregroundStyle(.white.opacity(0.45))
            } else {
                ProgressView().controlSize(.small)
            }
            if item.isMovie {
                Image(systemName: "play.circle.fill")
                    .font(.system(size: 22))
                    .foregroundStyle(.white.opacity(0.9))
                    .shadow(radius: 3)
            }
        }
    }

    private func load() {
        failed = false
        image = folder.cachedThumbnail(for: item.url)
        guard image == nil else { return }
        let url = item.url
        folder.thumbnail(for: url, side: max(width, thumbHeight)) { result in
            guard url == item.url else { return }
            image = result
            failed = result == nil
        }
    }
}
