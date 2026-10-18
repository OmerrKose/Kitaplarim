//
//  CurrentlyReadingWidget.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.08.2026.
//

import SwiftUI
import WidgetKit
import AppIntents

// MARK: - Editorial Widget Palette
private enum WidgetPalette {
    static let accent = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.820, green: 0.455, blue: 0.498, alpha: 1.0) // #D1747F luminous rose-burgundy
            : UIColor(red: 0.478, green: 0.149, blue: 0.196, alpha: 1.0) // #7A2632 classic burgundy
    })
    static let accentGradientEnd = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.902, green: 0.600, blue: 0.440, alpha: 1.0)
            : UIColor(red: 0.640, green: 0.240, blue: 0.280, alpha: 1.0)
    })
    static let accentSoft = accent.opacity(0.14)
    static let backgroundTop = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.125, green: 0.110, blue: 0.098, alpha: 1.0)
            : UIColor(red: 0.984, green: 0.973, blue: 0.953, alpha: 1.0)
    })
    static let backgroundBottom = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.086, green: 0.075, blue: 0.067, alpha: 1.0)
            : UIColor(red: 0.949, green: 0.929, blue: 0.894, alpha: 1.0)
    })
    static let surface = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.165, green: 0.145, blue: 0.129, alpha: 1.0)
            : UIColor.white
    })
    static let border = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor.white.withAlphaComponent(0.10)
            : UIColor(red: 0.855, green: 0.824, blue: 0.769, alpha: 0.85)
    })
    static let track = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor.white.withAlphaComponent(0.12)
            : UIColor.black.withAlphaComponent(0.08)
    })
}
// MARK: - Timeline Entry
public struct CurrentlyReadingEntry: TimelineEntry {
    public let date: Date
    public let book: CurrentlyReadingWidgetData?
    public let additionalBooks: [CurrentlyReadingWidgetData]
    public let goal: ReadingGoalWidgetData

    public init(
        date: Date,
        book: CurrentlyReadingWidgetData?,
        additionalBooks: [CurrentlyReadingWidgetData] = [],
        goal: ReadingGoalWidgetData = .placeholder
    ) {
        self.date = date
        self.book = book
        self.additionalBooks = additionalBooks
        self.goal = goal
    }
}

// MARK: - Timeline Provider
public struct CurrentlyReadingProvider: TimelineProvider {
    public init() {}

    public func placeholder(in context: Context) -> CurrentlyReadingEntry {
        CurrentlyReadingEntry(date: Date(), book: .placeholder, additionalBooks: [], goal: .placeholder)
    }

    public func getSnapshot(in context: Context, completion: @escaping (CurrentlyReadingEntry) -> Void) {
        if context.isPreview {
            completion(CurrentlyReadingEntry(date: Date(), book: .placeholder, additionalBooks: [], goal: .placeholder))
            return
        }
        let payload = WidgetDataSyncService.shared.loadPayload()
        let first = payload.currentlyReading.first
        let others = Array(payload.currentlyReading.dropFirst().prefix(2))
        completion(CurrentlyReadingEntry(date: Date(), book: first, additionalBooks: others, goal: payload.goal))
    }

    public func getTimeline(in context: Context, completion: @escaping (Timeline<CurrentlyReadingEntry>) -> Void) {
        let payload = WidgetDataSyncService.shared.loadPayload()
        let first = payload.currentlyReading.first
        let others = Array(payload.currentlyReading.dropFirst().prefix(2))
        let entry = CurrentlyReadingEntry(date: Date(), book: first, additionalBooks: others, goal: payload.goal)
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
                case .systemLarge:
                    largeView(book)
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
        .widgetURL(entry.book != nil ? URL(string: "kitaplarim://book/\(entry.book!.id.uuidString)") : URL(string: "kitaplarim://library"))
    }

    // MARK: - Small Family (Clean Editorial Book Status)
    private func smallView(_ book: CurrentlyReadingWidgetData) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            // Top Row: Cover on Left + Percentage Badge on Right
            HStack(alignment: .top, spacing: 10) {
                coverThumbnail(book, width: 44, height: 64)

                Spacer(minLength: 0)

                Text("%\(book.progressPercentage)")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(WidgetPalette.accent)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(WidgetPalette.accentSoft)
                    .clipShape(Capsule())
            }

            Spacer(minLength: 0)

            // Bottom Section: Full-width Title, Author & Sculpted Progress Bar
            VStack(alignment: .leading, spacing: 5) {
                Text(book.title)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .lineLimit(2)
                    .lineSpacing(1)
                    .foregroundStyle(.primary)

                Text(book.author)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                widgetProgressBar(progress: book.progress, height: 6)
                    .padding(.top, 1)

                HStack {
                    Text("Sayfa \(book.currentPage) / \(book.totalPages)")
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    Spacer()
                }
            }
        }
        .padding(14)
        .containerBackground(for: .widget) {
            widgetCanvasBackground
        }
    }

    // MARK: - Medium Family (2-Column Editorial Card)
    private func mediumView(_ book: CurrentlyReadingWidgetData) -> some View {
        HStack(alignment: .center, spacing: 14) {
            coverThumbnail(book, width: 74, height: 110)

            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top, spacing: 8) {
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 4) {
                            Circle()
                                .fill(Color.green)
                                .frame(width: 5, height: 5)
                            Text("ŞU AN OKUNUYOR")
                                .font(.system(size: 9, weight: .bold))
                                .tracking(0.6)
                                .foregroundStyle(WidgetPalette.accent)
                        }

                        Text(book.title)
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .lineLimit(2)
                            .foregroundStyle(.primary)

                        Text(book.author)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Text("%\(book.progressPercentage)")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(WidgetPalette.accent)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(WidgetPalette.accentSoft)
                        .clipShape(Capsule())
                        .fixedSize(horizontal: true, vertical: false)
                }

                Spacer(minLength: 0)

                VStack(spacing: 6) {
                    widgetProgressBar(progress: book.progress, height: 7)

                    HStack {
                        Text("Sayfa \(book.currentPage) / \(book.totalPages)")
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                        Spacer(minLength: 4)
                        if book.totalPages > book.currentPage {
                            Text("\(book.totalPages - book.currentPage) sayfa kaldı")
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(.tertiary)
                                .lineLimit(1)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(15)
        .containerBackground(for: .widget) {
            widgetCanvasBackground
        }
    }

    // MARK: - Large Family (Elevated Hero Card + Secondary Shelf / Goal Cards)
    private func largeView(_ book: CurrentlyReadingWidgetData) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            // Hero active book inside an elevated surface card
            HStack(alignment: .center, spacing: 14) {
                coverThumbnail(book, width: 78, height: 116)

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        HStack(spacing: 4) {
                            Circle()
                                .fill(Color.green)
                                .frame(width: 6, height: 6)
                            Text("ŞU AN OKUNUYOR")
                                .font(.system(size: 9, weight: .bold))
                                .tracking(0.8)
                                .foregroundStyle(WidgetPalette.accent)
                        }
                        Spacer()
                        Text("%\(book.progressPercentage)")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(WidgetPalette.accent)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(WidgetPalette.accentSoft)
                            .clipShape(Capsule())
                    }

                    Text(book.title)
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .lineLimit(2)
                        .foregroundStyle(.primary)

                    Text(book.author)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)

                    Spacer(minLength: 0)

                    VStack(spacing: 5) {
                        widgetProgressBar(progress: book.progress, height: 7)

                        HStack {
                            Text("Sayfa \(book.currentPage) / \(book.totalPages)")
                                .font(.system(size: 11, weight: .semibold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                            Spacer()
                            if book.totalPages > book.currentPage {
                                Text("\(book.totalPages - book.currentPage) sf kaldı")
                                    .font(.system(size: 11, weight: .medium, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(.tertiary)
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: 116, alignment: .leading)
            }
            .padding(12)
            .background(WidgetPalette.surface)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(WidgetPalette.border, lineWidth: 0.75)
            )

            if !entry.additionalBooks.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("DİĞER OKUNAN KİTAPLAR")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(0.8)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 2)

                    ForEach(entry.additionalBooks) { other in
                        Link(destination: URL(string: "kitaplarim://book/\(other.id.uuidString)")!) {
                            HStack(spacing: 10) {
                                coverThumbnail(other, width: 32, height: 46)
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(other.title)
                                            .font(.system(size: 13, weight: .bold, design: .rounded))
                                            .lineLimit(1)
                                            .foregroundStyle(.primary)
                                        Spacer(minLength: 4)
                                        Text("%\(other.progressPercentage)")
                                            .font(.system(size: 11, weight: .bold, design: .rounded))
                                            .monospacedDigit()
                                            .foregroundStyle(WidgetPalette.accent)
                                    }
                                    Text("\(other.author) • s. \(other.currentPage)/\(other.totalPages)")
                                        .font(.system(size: 11, weight: .medium))
                                        .monospacedDigit()
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                    widgetProgressBar(progress: other.progress, height: 4.5)
                                }
                            }
                            .padding(10)
                            .background(WidgetPalette.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(WidgetPalette.border, lineWidth: 0.75)
                            )
                        }
                    }
                }
            } else {
                Spacer(minLength: 0)
                VStack(alignment: .leading, spacing: 8) {
                    Text("\(String(entry.goal.targetYear)) OKUMA ÖZETİ")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(0.8)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 2)

                    HStack(spacing: 10) {
                        goalSummaryPill(icon: "book.closed.fill", title: "Yıllık Hedef", value: "\(entry.goal.readCount)/\(entry.goal.goalCount)")
                        goalSummaryPill(icon: "doc.text.fill", title: "Sayfa", value: "\(entry.goal.totalPagesRead)")
                        goalSummaryPill(icon: "flame.fill", title: "Seri", value: "\(entry.goal.streakDays) gün")
                    }
                }
            }

            Spacer(minLength: 0)
        }
        .padding(15)
        .containerBackground(for: .widget) {
            widgetCanvasBackground
        }
    }

    private func goalSummaryPill(icon: String, title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.caption2)
                    .foregroundStyle(WidgetPalette.accent)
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
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(WidgetPalette.surface)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(WidgetPalette.border, lineWidth: 0.75)
        )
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
            widgetCanvasBackground
        }
    }

    // MARK: - Visual Helpers (Canvas, Progress Bar, Cover with Spine)
    private var widgetCanvasBackground: some View {
        LinearGradient(
            colors: [WidgetPalette.backgroundTop, WidgetPalette.backgroundBottom],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private func widgetProgressBar(progress: Double, height: CGFloat) -> some View {
        let clamped = min(max(progress, 0.0), 1.0)
        return GeometryReader { geo in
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

        return ZStack(alignment: .leading) {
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
