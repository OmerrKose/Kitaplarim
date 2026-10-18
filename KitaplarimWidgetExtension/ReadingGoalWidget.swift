//
//  ReadingGoalWidget.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.08.2026.
//

import SwiftUI
import WidgetKit

// MARK: - Timeline Entry
public struct ReadingGoalEntry: TimelineEntry {
    public let date: Date
    public let goal: ReadingGoalWidgetData

    public init(date: Date, goal: ReadingGoalWidgetData) {
        self.date = date
        self.goal = goal
    }
}

// MARK: - Timeline Provider
public struct ReadingGoalProvider: TimelineProvider {
    public init() {}

    public func placeholder(in context: Context) -> ReadingGoalEntry {
        ReadingGoalEntry(date: Date(), goal: .placeholder)
    }

    public func getSnapshot(in context: Context, completion: @escaping (ReadingGoalEntry) -> Void) {
        let payload = WidgetDataSyncService.shared.loadPayload()
        completion(ReadingGoalEntry(date: Date(), goal: payload.goal))
    }

    public func getTimeline(in context: Context, completion: @escaping (Timeline<ReadingGoalEntry>) -> Void) {
        let payload = WidgetDataSyncService.shared.loadPayload()
        let entry = ReadingGoalEntry(date: Date(), goal: payload.goal)
        let nextUpdate = Calendar.current.date(byAdding: .hour, value: 1, to: Date()) ?? Date()
        let timeline = Timeline(entries: [entry], policy: .after(nextUpdate))
        completion(timeline)
    }
}

// MARK: - Widget View
public struct ReadingGoalWidgetView: View {
    let entry: ReadingGoalEntry
    @Environment(\.widgetFamily) var family

    private let accentColor = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.820, green: 0.455, blue: 0.498, alpha: 1.0)
            : UIColor(red: 0.478, green: 0.149, blue: 0.196, alpha: 1.0)
    })
    private let accentWarm = Color(red: 0.85, green: 0.52, blue: 0.24)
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
    public init(entry: ReadingGoalEntry) {
        self.entry = entry
    }

    public var body: some View {
        Group {
            switch family {
            case .systemSmall:
                smallView(entry.goal)
            case .systemMedium:
                mediumView(entry.goal)
            case .systemLarge:
                largeView(entry.goal)
            case .accessoryCircular:
                accessoryCircularView(entry.goal)
            case .accessoryInline:
                accessoryInlineView(entry.goal)
            default:
                smallView(entry.goal)
            }
        }
        .widgetURL(URL(string: "kitaplarim://stats"))
    }

    // MARK: - Circular Ring Helper (No scaleEffect distortion)
    private func progressRing(_ goal: ReadingGoalWidgetData, size: CGFloat, lineWidth: CGFloat, valueFontSize: CGFloat) -> some View {
        ZStack {
            Circle()
                .stroke(accentColor.opacity(0.14), lineWidth: lineWidth)

            Circle()
                .trim(from: 0, to: CGFloat(goal.progress))
                .stroke(
                    AngularGradient(
                        colors: [accentColor, accentWarm, accentColor],
                        center: .center
                    ),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))

            VStack(spacing: 1) {
                Text("\(goal.readCount)")
                    .font(.system(size: valueFontSize, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.primary)
                Text("/ \(goal.goalCount)")
                    .font(.system(size: max(10, valueFontSize * 0.45), weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: size, height: size)
    }

    // MARK: - Small Family
    private func smallView(_ goal: ReadingGoalWidgetData) -> some View {
        VStack(spacing: 8) {
            HStack {
                Text("\(String(goal.targetYear)) HEDEFİ")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(0.6)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Spacer(minLength: 4)
                Text("%\(goal.progressPercentage)")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(accentColor)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(accentColor.opacity(0.14))
                    .clipShape(Capsule())
            }

            Spacer(minLength: 0)

            progressRing(goal, size: 72, lineWidth: 8, valueFontSize: 21)

            Spacer(minLength: 0)

            HStack {
                HStack(spacing: 3) {
                    Image(systemName: "doc.text.fill")
                        .font(.system(size: 9))
                        .foregroundStyle(accentColor)
                    Text("\(goal.totalPagesRead) sf")
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 4)
                if goal.streakDays > 0 {
                    HStack(spacing: 2) {
                        Image(systemName: "flame.fill")
                            .font(.system(size: 9))
                        Text("\(goal.streakDays)g")
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .monospacedDigit()
                    }
                    .foregroundStyle(.orange)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(cardSurface)
            .clipShape(Capsule())
            .overlay(Capsule().strokeBorder(cardBorder, lineWidth: 0.75))
        }
        .padding(13)
        .containerBackground(for: .widget) {
            paperBackground
        }
    }

    // MARK: - Medium Family
    private func mediumView(_ goal: ReadingGoalWidgetData) -> some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(spacing: 6) {
                progressRing(goal, size: 84, lineWidth: 9, valueFontSize: 23)
                Text("%\(goal.progressPercentage) Tamamlandı")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(accentColor)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(accentColor.opacity(0.12))
                    .clipShape(Capsule())
                    .lineLimit(1)
            }
            .fixedSize(horizontal: true, vertical: false)

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("\(String(goal.targetYear)) OKUMA ANALİZİ")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(0.7)
                        .foregroundStyle(accentColor)
                        .lineLimit(1)
                    Spacer()
                }

                HStack(spacing: 8) {
                    statTile(icon: "book.closed.fill", color: accentColor, title: "Okunan Kitap", value: "\(goal.readCount) / \(goal.goalCount)")
                    statTile(icon: "doc.text.fill", color: .teal, title: "Toplam Sayfa", value: "\(goal.totalPagesRead)")
                }

                HStack(spacing: 5) {
                    Image(systemName: "flame.fill")
                        .font(.caption2)
                        .foregroundStyle(.orange)
                    Text(goal.streakDays > 0 ? "\(goal.streakDays) gün kesintisiz okuma serisi" : "Bugün yeni bir okuma serisi başlat")
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundStyle(goal.streakDays > 0 ? .orange : .secondary)
                        .lineLimit(1)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(cardSurface)
                .clipShape(Capsule())
                .overlay(Capsule().strokeBorder(cardBorder, lineWidth: 0.75))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(15)
        .containerBackground(for: .widget) {
            paperBackground
        }
    }

    // MARK: - Large Family
    private func largeView(_ goal: ReadingGoalWidgetData) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("YILLIK OKUMA HEDEFİ")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(0.8)
                        .foregroundStyle(accentColor)
                    Text("\(String(goal.targetYear)) Okuma Yolculuğu")
                        .font(.system(.headline, design: .rounded).weight(.bold))
                        .foregroundStyle(.primary)
                }
                Spacer()
                Text("%\(goal.progressPercentage)")
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(accentColor)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(accentColor.opacity(0.14))
                    .clipShape(Capsule())
            }

            HStack(spacing: 20) {
                progressRing(goal, size: 106, lineWidth: 10, valueFontSize: 28)

                VStack(alignment: .leading, spacing: 8) {
                    let remaining = max(0, goal.goalCount - goal.readCount)
                    Text(remaining == 0 ? "Yıllık hedefini tamamladın! 🎉" : "Hedefe \(remaining) kitap kaldı")
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .foregroundStyle(.primary)
                    Text("Her gün düzenli okuma alışkanlığı ile yıllık hedefine adım adım ilerle.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(3)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(cardSurface)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(cardBorder, lineWidth: 0.75)
            )

            HStack(spacing: 10) {
                statTile(icon: "book.closed.fill", color: accentColor, title: "Bitirilen", value: "\(goal.readCount) Kitap")
                statTile(icon: "doc.text.fill", color: .teal, title: "Okunan", value: "\(goal.totalPagesRead) sf")
                statTile(icon: "flame.fill", color: .orange, title: "Seri", value: "\(goal.streakDays) Gün")
            }

            Spacer(minLength: 0)
        }
        .padding(15)
        .containerBackground(for: .widget) {
            paperBackground
        }
    }

    private func statTile(icon: String, color: Color, title: String, value: String) -> some View {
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
        .padding(9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cardSurface)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(cardBorder, lineWidth: 0.75)
        )
    }

    // MARK: - Lock Screen
    private func accessoryCircularView(_ goal: ReadingGoalWidgetData) -> some View {
        Gauge(value: goal.progress) {
            Image(systemName: "book.fill")
        } currentValueLabel: {
            Text("\(goal.readCount)")
                .font(.headline)
                .monospacedDigit()
        }
        .gaugeStyle(.accessoryCircular)
        .containerBackground(for: .widget) { Color.clear }
    }

    private func accessoryInlineView(_ goal: ReadingGoalWidgetData) -> some View {
        Text("🎯 \(goal.readCount)/\(goal.goalCount) Kitap (%\(goal.progressPercentage))")
            .containerBackground(for: .widget) { Color.clear }
    }
}

// MARK: - Widget Configuration
public struct ReadingGoalWidget: Widget {
    public let kind: String = "ReadingGoalWidget"

    public init() {}

    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: ReadingGoalProvider()) { entry in
            ReadingGoalWidgetView(entry: entry)
        }
        .configurationDisplayName("Okuma Hedefi")
        .description("Yıllık okuma hedefinizi ve tamamlanan kitap sayınızı takip edin.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryCircular, .accessoryInline])
        .contentMarginsDisabled()
    }
}
