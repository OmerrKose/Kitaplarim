//
//  CurrentlyReadingWidget.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.08.2026.
//

import SwiftUI
import WidgetKit

// MARK: - Widget View
public struct CurrentlyReadingWidgetView: View {
    let entry: CurrentlyReadingEntry
    @Environment(\.widgetFamily) var family

    public init(entry: CurrentlyReadingEntry) {
        self.entry = entry
    }

    public var body: some View {
        Group {
            if let book = entry.book {
                switch family {
                case .systemSmall:
                    CurrentlyReadingSmallView(book: book)
                case .systemMedium:
                    CurrentlyReadingMediumView(book: book)
                case .systemLarge:
                    CurrentlyReadingLargeView(entry: entry, book: book)
                case .accessoryRectangular:
                    accessoryRectangularView(book)
                case .accessoryInline:
                    accessoryInlineView(book)
                default:
                    CurrentlyReadingSmallView(book: book)
                }
            } else {
                emptyView
            }
        }
        .widgetURL(entry.book != nil ? URL(string: "kitaplarim://book/\(entry.book!.id.uuidString)") : URL(string: "kitaplarim://library"))
    }

    // MARK: - Lock Screen
    private func accessoryRectangularView(_ book: CurrentlyReadingWidgetData) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Image(systemName: "book.fill")
                Text(book.title)
                    .font(.headline)
                    .lineLimit(1)
            }
            ProgressView(value: book.progress)
            Text("s. \(book.currentPage)/\(book.totalPages) (%\(book.progressPercentage))")
                .font(.caption2)
                .monospacedDigit()
                .foregroundStyle(.secondary)
        }
        .containerBackground(for: .widget) { Color.clear }
    }

    private func accessoryInlineView(_ book: CurrentlyReadingWidgetData) -> some View {
        Text("📖 \(book.title) (s. \(book.currentPage)/\(book.totalPages))")
            .containerBackground(for: .widget) { Color.clear }
    }

    // MARK: - Empty State View
    private var emptyView: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(WidgetPalette.accentSoft)
                    .frame(width: 44, height: 44)
                Image(systemName: "books.vertical.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(WidgetPalette.accent)
            }
            Text("Şu an okunan kitap yok")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)
            Text("Kütüphanenden bir kitap seçerek okumaya başla")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(16)
        .containerBackground(for: .widget) {
            WidgetPalette.paperBackground
        }
    }
}

// MARK: - Widget Configuration
public struct CurrentlyReadingWidget: Widget {
    public let kind: String = "CurrentlyReadingWidget"

    public init() {}

    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: CurrentlyReadingProvider()) { entry in
            CurrentlyReadingWidgetView(entry: entry)
        }
        .configurationDisplayName("Şu An Okunan")
        .description("Okuduğunuz kitabın sayfa ilerlemesini takip edin ve doğrudan widget'tan sayfa ekleyin.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular, .accessoryInline])
        .contentMarginsDisabled()
    }
}
