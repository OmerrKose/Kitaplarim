//
//  CurrentlyReadingWidget.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.08.2026.
//

import SwiftUI
import WidgetKit
import AppIntents

// MARK: - Timeline Entry
public struct CurrentlyReadingEntry: TimelineEntry {
    public let date: Date
    public let book: CurrentlyReadingWidgetData?

    public init(date: Date, book: CurrentlyReadingWidgetData?) {
        self.date = date
        self.book = book
    }
}

// MARK: - Timeline Provider
public struct CurrentlyReadingProvider: TimelineProvider {
    public init() {}

    public func placeholder(in context: Context) -> CurrentlyReadingEntry {
        CurrentlyReadingEntry(date: Date(), book: .placeholder)
    }

    public func getSnapshot(in context: Context, completion: @escaping (CurrentlyReadingEntry) -> Void) {
        let payload = WidgetDataSyncService.shared.loadPayload()
        let entry = CurrentlyReadingEntry(date: Date(), book: payload.currentlyReading.first ?? .placeholder)
        completion(entry)
    }

    public func getTimeline(in context: Context, completion: @escaping (Timeline<CurrentlyReadingEntry>) -> Void) {
        let payload = WidgetDataSyncService.shared.loadPayload()
        let entry = CurrentlyReadingEntry(date: Date(), book: payload.currentlyReading.first)
        // Refresh every 30 minutes or on demand
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date()
        let timeline = Timeline(entries: [entry], policy: .after(nextUpdate))
        completion(timeline)
    }
}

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
                    smallView(book)
                case .systemMedium:
                    mediumView(book)
                case .accessoryRectangular:
                    accessoryRectangularView(book)
                case .accessoryInline:
                    accessoryInlineView(book)
                default:
                    smallView(book)
                }
            } else {
                emptyView
            }
        }
        .widgetURL(family == .accessoryRectangular || family == .accessoryInline ? (entry.book != nil ? URL(string: "kitaplarim://book/\(entry.book!.id.uuidString)") : URL(string: "kitaplarim://library")) : nil)
    }

    // MARK: - Small Family
    private func smallView(_ book: CurrentlyReadingWidgetData) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Link(destination: URL(string: "kitaplarim://book/\(book.id.uuidString)")!) {
                VStack(alignment: .leading, spacing: 5) {
                    HStack(alignment: .top) {
                        coverThumbnail(book, width: 34, height: 48)
                        Spacer()
                        Text("%\(book.progressPercentage)")
                            .font(.caption2.bold())
                            .foregroundStyle(.indigo)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(Color.indigo.opacity(0.12))
                            .clipShape(Capsule())
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text(book.title)
                            .font(.caption.bold())
                            .lineLimit(1)
                            .foregroundStyle(.primary)

                        Text(book.author)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }

                    ProgressView(value: book.progress)
                        .tint(.indigo)
                }
            }

            Spacer(minLength: 0)

            HStack(alignment: .center) {
                Text("s. \(book.currentPage)/\(book.totalPages)")
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary)

                Spacer()

                Button(intent: IncrementReadingProgressIntent(bookId: book.id, delta: 10)) {
                    HStack(spacing: 2) {
                        Image(systemName: "plus")
                            .font(.system(size: 9, weight: .bold))
                        Text("10 sf")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.indigo)
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .frame(minWidth: 50, minHeight: 32)
                .contentShape(Rectangle())
            }
        }
        .padding(12)
        .containerBackground(for: .widget) {
            Color(uiColor: .systemBackground)
        }
    }

    // MARK: - Medium Family
    private func mediumView(_ book: CurrentlyReadingWidgetData) -> some View {
        HStack(spacing: 14) {
            Link(destination: URL(string: "kitaplarim://book/\(book.id.uuidString)")!) {
                HStack(spacing: 14) {
                    coverThumbnail(book, width: 70, height: 104)

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(book.title)
                                    .font(.subheadline.bold())
                                    .lineLimit(1)
                                    .foregroundStyle(.primary)

                                Text(book.author)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }

                            Spacer()

                            Text("%\(book.progressPercentage)")
                                .font(.subheadline.bold())
                                .foregroundStyle(.indigo)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Color.indigo.opacity(0.12))
                                .clipShape(Capsule())
                        }

                        VStack(spacing: 4) {
                            ProgressView(value: book.progress)
                                .tint(.indigo)

                            HStack {
                                Text("Sayfa \(book.currentPage) / \(book.totalPages)")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                Spacer()
                                if book.totalPages > book.currentPage {
                                    Text("\(book.totalPages - book.currentPage) sayfa kaldı")
                                        .font(.caption2)
                                        .foregroundStyle(.tertiary)
                                }
                            }
                        }
                    }
                }
            }

            VStack {
                Spacer()

                HStack(spacing: 8) {
                    Button(intent: IncrementReadingProgressIntent(bookId: book.id, delta: 5)) {
                        HStack(spacing: 2) {
                            Image(systemName: "plus")
                                .font(.system(size: 9, weight: .bold))
                            Text("5 sf")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                        }
                        .foregroundStyle(.indigo)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.indigo.opacity(0.14))
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .frame(minWidth: 46, minHeight: 32)
                    .contentShape(Rectangle())

                    Button(intent: IncrementReadingProgressIntent(bookId: book.id, delta: 10)) {
                        HStack(spacing: 2) {
                            Image(systemName: "plus")
                                .font(.system(size: 9, weight: .bold))
                            Text("10 sf")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.indigo)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .frame(minWidth: 50, minHeight: 32)
                    .contentShape(Rectangle())
                }
            }
        }
        .padding(14)
        .containerBackground(for: .widget) {
            Color(uiColor: .systemBackground)
        }
    }

    // MARK: - Lock Screen
    private func accessoryRectangularView(_ book: CurrentlyReadingWidgetData) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Image(systemName: "book.fill")
                Text(book.title)
                    .font(.headline)
                    .lineLimit(1)
            }
            ProgressView(value: book.progress)
            Text("s. \(book.currentPage)/\(book.totalPages) (% \(book.progressPercentage))")
                .font(.caption2)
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
        VStack(spacing: 6) {
            Image(systemName: "books.vertical.fill")
                .font(.title2)
                .foregroundStyle(.indigo)
            Text("Şu an okunan kitap yok")
                .font(.caption.bold())
                .foregroundStyle(.primary)
            Text("Kütüphanenden bir kitap seç")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding()
        .containerBackground(for: .widget) {
            Color(uiColor: .systemBackground)
        }
    }

    // MARK: - Helpers
    private func coverThumbnail(_ book: CurrentlyReadingWidgetData, width: CGFloat, height: CGFloat) -> some View {
        let loadedImage: UIImage? = {
            if let fileURL = book.coverFileURL, let img = UIImage(contentsOfFile: fileURL.path) {
                return img
            }
            if let data = book.coverImageData, let img = UIImage(data: data) {
                return img
            }
            return nil
        }()

        return Group {
            if let uiImage = loadedImage {
                Image(uiImage: uiImage)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color.indigo.opacity(0.15))
                    .overlay {
                        Image(systemName: "book.closed.fill")
                            .font(.system(size: height > 70 ? 24 : 14))
                            .foregroundStyle(.indigo)
                    }
            }
        }
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .shadow(radius: 2)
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
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline])
    }
}
