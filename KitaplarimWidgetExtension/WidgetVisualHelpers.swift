//
//  WidgetVisualHelpers.swift
//  KitaplarimWidgetExtension
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI
import UIKit

public struct WidgetProgressBar: View {
    let progress: Double
    let height: CGFloat

    public init(progress: Double, height: CGFloat) {
        self.progress = progress
        self.height = height
    }

    public var body: some View {
        let clamped = min(max(progress, 0.0), 1.0)
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(WidgetPalette.track)
                    .frame(height: height)

                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [WidgetPalette.accent, WidgetPalette.accentGradientEnd],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: max(height, geo.size.width * clamped), height: height)
            }
        }
        .frame(height: height)
    }
}

public struct WidgetCoverThumbnailView: View {
    let book: CurrentlyReadingWidgetData
    let width: CGFloat
    let height: CGFloat

    public init(book: CurrentlyReadingWidgetData, width: CGFloat, height: CGFloat) {
        self.book = book
        self.width = width
        self.height = height
    }

    private var loadedImage: UIImage? {
        if let fileURL = book.coverFileURL, let img = UIImage(contentsOfFile: fileURL.path) {
            return img
        }
        if let data = book.coverImageData, let img = UIImage(data: data) {
            return img
        }
        return nil
    }

    public var body: some View {
        ZStack(alignment: .leading) {
            if let uiImage = loadedImage {
                Image(uiImage: uiImage)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: width, height: height)
                    .clipped()
            } else {
                ZStack {
                    LinearGradient(
                        colors: [WidgetPalette.accent.opacity(0.24), WidgetPalette.accent.opacity(0.10)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .strokeBorder(WidgetPalette.accent.opacity(0.25), lineWidth: 0.75)
                        .padding(4)
                    Image(systemName: "book.closed.fill")
                        .font(.system(size: height > 70 ? 22 : 14, weight: .semibold))
                        .foregroundStyle(WidgetPalette.accent)
                }
                .frame(width: width, height: height)
            }

            // Subtle left-edge book spine highlight
            LinearGradient(
                colors: [.black.opacity(0.18), .white.opacity(0.22), .clear],
                startPoint: .leading,
                endPoint: .trailing
            )
            .frame(width: 5, height: height)
        }
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .strokeBorder(.black.opacity(0.12), lineWidth: 0.5)
        )
        .shadow(color: .black.opacity(0.18), radius: 3, x: 0, y: 2)
    }
}

public extension View {
    /// Elevated card: surface fill, rounded clip and hairline border.
    func widgetSurface(cornerRadius: CGFloat) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        return background(WidgetPalette.surface)
            .clipShape(shape)
            .overlay(shape.strokeBorder(WidgetPalette.border, lineWidth: 0.75))
    }

    /// Capsule variant of `widgetSurface(cornerRadius:)`.
    func widgetSurfaceCapsule() -> some View {
        background(WidgetPalette.surface)
            .clipShape(Capsule())
            .overlay(Capsule().strokeBorder(WidgetPalette.border, lineWidth: 0.75))
    }
}

public struct WidgetStatTile: View {
    let icon: String
    let color: Color
    let title: String
    let value: String
    let padding: CGFloat
    let cornerRadius: CGFloat

    public init(
        icon: String,
        color: Color = WidgetPalette.accent,
        title: String,
        value: String,
        padding: CGFloat,
        cornerRadius: CGFloat
    ) {
        self.icon = icon
        self.color = color
        self.title = title
        self.value = value
        self.padding = padding
        self.cornerRadius = cornerRadius
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.caption2)
                    .foregroundStyle(color)
                Text(title)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Text(value)
                .font(.system(.subheadline, design: .rounded).weight(.bold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .foregroundStyle(.primary)
        }
        .padding(padding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .widgetSurface(cornerRadius: cornerRadius)
    }
}
