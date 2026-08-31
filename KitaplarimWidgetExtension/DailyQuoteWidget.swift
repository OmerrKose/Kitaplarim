//
//  DailyQuoteWidget.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.08.2026.
//

import SwiftUI
import WidgetKit

// MARK: - Timeline Entry
public struct DailyQuoteEntry: TimelineEntry {
    public let date: Date
    public let quote: DailyQuoteWidgetData?

    public init(date: Date, quote: DailyQuoteWidgetData?) {
        self.date = date
        self.quote = quote
    }
}

// MARK: - Timeline Provider
public struct DailyQuoteProvider: TimelineProvider {
    public init() {}

    public func placeholder(in context: Context) -> DailyQuoteEntry {
        DailyQuoteEntry(date: Date(), quote: .placeholder)
    }

    public func getSnapshot(in context: Context, completion: @escaping (DailyQuoteEntry) -> Void) {
        let payload = WidgetDataSyncService.shared.loadPayload()
        let randomQuote = payload.quotes.randomElement() ?? .placeholder
        completion(DailyQuoteEntry(date: Date(), quote: randomQuote))
    }

    public func getTimeline(in context: Context, completion: @escaping (Timeline<DailyQuoteEntry>) -> Void) {
        let payload = WidgetDataSyncService.shared.loadPayload()
        let quotes = payload.quotes.isEmpty ? [DailyQuoteWidgetData.placeholder] : payload.quotes
        
        var entries: [DailyQuoteEntry] = []
        let calendar = Calendar.current
        var currentDate = Date()

        // Generate quotes rotating every 6 hours
        for i in 0..<4 {
            let quote = quotes[(i + Int(currentDate.timeIntervalSince1970 / 21600)) % quotes.count]
            entries.append(DailyQuoteEntry(date: currentDate, quote: quote))
            currentDate = calendar.date(byAdding: .hour, value: 6, to: currentDate) ?? currentDate
        }

        let timeline = Timeline(entries: entries, policy: .atEnd)
        completion(timeline)
    }
}

// MARK: - Widget View
public struct DailyQuoteWidgetView: View {
    let entry: DailyQuoteEntry
    @Environment(\.widgetFamily) var family

    public init(entry: DailyQuoteEntry) {
        self.entry = entry
    }

    public var body: some View {
        Group {
            if let quote = entry.quote {
                switch family {
                case .systemMedium:
                    mediumView(quote)
                case .systemLarge:
                    largeView(quote)
                default:
                    mediumView(quote)
                }
            } else {
                emptyView
            }
        }
        .widgetURL(URL(string: "kitaplarim://quotes"))
    }

    // MARK: - Medium Family
    private func mediumView(_ quote: DailyQuoteWidgetData) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Günün Alıntısı", systemImage: "quote.opening")
                    .font(.caption.bold())
                    .foregroundStyle(.indigo)
                Spacer()
                if let page = quote.pageNumber, page > 0 {
                    Text("s. \(page)")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }

            Text("“\(quote.text)”")
                .font(.system(.subheadline, design: .serif))
                .italic()
                .lineSpacing(3)
                .lineLimit(3)
                .foregroundStyle(.primary)

            Spacer(minLength: 0)

            HStack {
                VStack(alignment: .leading, spacing: 1) {
                    Text(quote.bookTitle)
                        .font(.caption.bold())
                        .lineLimit(1)
                        .foregroundStyle(.primary)

                    if !quote.author.isEmpty {
                        Text(quote.author)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                Spacer()
            }
        }
        .padding(14)
        .containerBackground(for: .widget) {
            Color(uiColor: .systemBackground)
        }
    }

    // MARK: - Large Family
    private func largeView(_ quote: DailyQuoteWidgetData) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("Kitaplığından Bir Alıntı", systemImage: "quote.opening")
                    .font(.subheadline.bold())
                    .foregroundStyle(.indigo)
                Spacer()
                Image(systemName: "bookmark.fill")
                    .font(.caption)
                    .foregroundStyle(.indigo.opacity(0.6))
            }

            Spacer()

            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: "quote.bubble.fill")
                    .font(.title3)
                    .foregroundStyle(.indigo.opacity(0.4))

                Text("“\(quote.text)”")
                    .font(.system(size: 18, weight: .regular, design: .serif))
                    .italic()
                    .lineSpacing(6)
                    .foregroundStyle(.primary)
            }

            Spacer()

            Divider()

            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(quote.bookTitle)
                        .font(.headline)
                        .lineLimit(1)

                    if !quote.author.isEmpty {
                        Text(quote.author)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                Spacer()
                if let page = quote.pageNumber, page > 0 {
                    Text("Sayfa \(page)")
                        .font(.caption.bold())
                        .foregroundStyle(.indigo)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.indigo.opacity(0.12))
                        .clipShape(Capsule())
                }
            }
        }
        .padding(18)
        .containerBackground(for: .widget) {
            Color(uiColor: .systemBackground)
        }
    }

    // MARK: - Empty View
    private var emptyView: some View {
        VStack(spacing: 6) {
            Image(systemName: "quote.opening")
                .font(.title2)
                .foregroundStyle(.indigo)
            Text("Henüz alıntı eklenmedi")
                .font(.caption.bold())
            Text("Kitap detayından yeni bir alıntı kaydedin")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding()
        .containerBackground(for: .widget) {
            Color(uiColor: .systemBackground)
        }
    }
}

// MARK: - Widget Configuration
public struct DailyQuoteWidget: Widget {
    public let kind: String = "DailyQuoteWidget"

    public init() {}

    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: DailyQuoteProvider()) { entry in
            DailyQuoteWidgetView(entry: entry)
        }
        .configurationDisplayName("Günün Alıntısı")
        .description("Kitaplarınızdan kaydettiğiniz alıntılardan ilham alın.")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}
