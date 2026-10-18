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

    private let accentColor = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.820, green: 0.455, blue: 0.498, alpha: 1.0)
            : UIColor(red: 0.478, green: 0.149, blue: 0.196, alpha: 1.0)
    })
    private let paperTop = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.125, green: 0.110, blue: 0.098, alpha: 1.0)
            : UIColor(red: 0.984, green: 0.973, blue: 0.953, alpha: 1.0)
    })
    private let paperBottom = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.086, green: 0.075, blue: 0.067, alpha: 1.0)
            : UIColor(red: 0.949, green: 0.929, blue: 0.894, alpha: 1.0)
    })
    private let cardSurface = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.165, green: 0.145, blue: 0.129, alpha: 1.0)
            : UIColor.white
    })
    private let cardBorder = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor.white.withAlphaComponent(0.10)
            : UIColor(red: 0.855, green: 0.824, blue: 0.769, alpha: 0.85)
    })

    private var paperBackground: some View {
        LinearGradient(colors: [paperTop, paperBottom], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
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
        ZStack(alignment: .topTrailing) {
            Text("“")
                .font(.system(size: 64, weight: .bold, design: .serif))
                .foregroundStyle(accentColor.opacity(0.10))
                .offset(x: -4, y: -12)

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Label("GÜNÜN ALINTISI", systemImage: "quote.opening")
                        .font(.system(size: 9, weight: .bold))
                        .tracking(0.7)
                        .foregroundStyle(accentColor)
                    Spacer()
                    if let page = quote.pageNumber, page > 0 {
                        Text("s. \(page)")
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(accentColor)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(accentColor.opacity(0.12))
                            .clipShape(Capsule())
                    }
                }

                Spacer(minLength: 0)

                Text("“\(quote.text)”")
                    .font(.system(size: 14, weight: .medium, design: .serif))
                    .italic()
                    .lineSpacing(2.5)
                    .lineLimit(3)
                    .minimumScaleFactor(0.85)
                    .foregroundStyle(.primary)

                Spacer(minLength: 0)

                HStack(spacing: 6) {
                    Image(systemName: "book.closed.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(accentColor)
                    Text(quote.bookTitle)
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .lineLimit(1)
                        .foregroundStyle(.primary)

                    if !quote.author.isEmpty {
                        Text("• \(quote.author)")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(cardSurface)
                .clipShape(Capsule())
                .overlay(Capsule().strokeBorder(cardBorder, lineWidth: 0.75))
            }
        }
        .padding(14)
        .containerBackground(for: .widget) {
            paperBackground
        }
    }

    // MARK: - Large Family
    private func largeView(_ quote: DailyQuoteWidgetData) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("KİTAPLIĞINDAN BİR ALINTI", systemImage: "quote.opening")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(0.8)
                    .foregroundStyle(accentColor)
                Spacer()
                Image(systemName: "bookmark.fill")
                    .font(.caption)
                    .foregroundStyle(accentColor)
            }

            ZStack(alignment: .topLeading) {
                Text("“")
                    .font(.system(size: 80, weight: .bold, design: .serif))
                    .foregroundStyle(accentColor.opacity(0.09))
                    .offset(x: -6, y: -18)

                Text("“\(quote.text)”")
                    .font(.system(size: 18, weight: .regular, design: .serif))
                    .italic()
                    .lineSpacing(6)
                    .lineLimit(7)
                    .minimumScaleFactor(0.75)
                    .foregroundStyle(.primary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            }
            .padding(16)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(cardSurface)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(cardBorder, lineWidth: 0.75)
            )

            HStack(alignment: .center, spacing: 10) {
                ZStack {
                    Circle()
                        .fill(accentColor.opacity(0.14))
                        .frame(width: 32, height: 32)
                    Image(systemName: "book.closed.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(accentColor)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(quote.bookTitle)
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .lineLimit(1)
                        .foregroundStyle(.primary)

                    if !quote.author.isEmpty {
                        Text(quote.author)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 8)
                if let page = quote.pageNumber, page > 0 {
                    Text("Sayfa \(page)")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(accentColor)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(accentColor.opacity(0.14))
                        .clipShape(Capsule())
                }
            }
        }
        .padding(15)
        .containerBackground(for: .widget) {
            paperBackground
        }
    }

    // MARK: - Empty View
    private var emptyView: some View {
        VStack(spacing: 6) {
            Image(systemName: "quote.opening")
                .font(.title2)
                .foregroundStyle(accentColor)
            Text("Henüz alıntı eklenmedi")
                .font(.caption.bold())
            Text("Kitap detayından yeni bir alıntı kaydedin")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding()
        .containerBackground(for: .widget) {
            paperBackground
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
        .contentMarginsDisabled()
    }
}
