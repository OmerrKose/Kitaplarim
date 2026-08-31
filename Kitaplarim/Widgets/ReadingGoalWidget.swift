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

    // MARK: - Small Family
    private func smallView(_ goal: ReadingGoalWidgetData) -> some View {
        VStack(spacing: 8) {
            HStack {
                Text("\(String(goal.targetYear)) Hedefi")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                Spacer()
                Image(systemName: "flag.fill")
                    .font(.caption)
                    .foregroundStyle(.indigo)
            }

            Gauge(value: goal.progress) {
                Image(systemName: "books.vertical.fill")
                    .font(.caption2)
                    .foregroundStyle(.indigo)
            } currentValueLabel: {
                Text("\(goal.readCount)")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
            }
            .gaugeStyle(.accessoryCircularCapacity)
            .tint(LinearGradient(colors: [.indigo, .purple], startPoint: .topLeading, endPoint: .bottomTrailing))
            .scaleEffect(1.15)

            HStack {
                Text("Hedef: \(goal.goalCount) Kitap")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Spacer()
                Text("%\(goal.progressPercentage)")
                    .font(.caption2.bold())
                    .foregroundStyle(.indigo)
            }
        }
        .padding(12)
        .containerBackground(for: .widget) {
            Color(uiColor: .systemBackground)
        }
    }

    // MARK: - Medium Family
    private func mediumView(_ goal: ReadingGoalWidgetData) -> some View {
        HStack(spacing: 18) {
            // Left Gauge
            VStack(spacing: 4) {
                Gauge(value: goal.progress) {
                    Image(systemName: "flag.fill")
                        .font(.caption2)
                        .foregroundStyle(.indigo)
                } currentValueLabel: {
                    VStack(spacing: 0) {
                        Text("\(goal.readCount)")
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                        Text("/\(goal.goalCount)")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.secondary)
                    }
                }
                .gaugeStyle(.accessoryCircularCapacity)
                .tint(LinearGradient(colors: [.indigo, .purple], startPoint: .topLeading, endPoint: .bottomTrailing))
                .scaleEffect(1.25)
                .frame(width: 80, height: 80)

                Text("%\(goal.progressPercentage) Tamamlandı")
                    .font(.caption2.bold())
                    .foregroundStyle(.indigo)
            }

            // Right Stats Details
            VStack(alignment: .leading, spacing: 8) {
                Text("\(String(goal.targetYear)) Okuma Analizi")
                    .font(.headline)
                    .foregroundStyle(.primary)

                HStack(spacing: 12) {
                    statTile(icon: "book.fill", color: .indigo, title: "Okunan Kitap", value: "\(goal.readCount)")
                    statTile(icon: "doc.text.fill", color: .teal, title: "Toplam Sayfa", value: "\(goal.totalPagesRead)")
                }

                if goal.streakDays > 0 {
                    HStack(spacing: 4) {
                        Image(systemName: "flame.fill")
                            .font(.caption)
                            .foregroundStyle(.orange)
                        Text("\(goal.streakDays) gün okuma serisi 🔥")
                            .font(.caption2.bold())
                            .foregroundStyle(.orange)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.orange.opacity(0.12))
                    .clipShape(Capsule())
                }
            }
            Spacer()
        }
        .padding(14)
        .containerBackground(for: .widget) {
            Color(uiColor: .systemBackground)
        }
    }

    private func statTile(icon: String, color: Color, title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.caption2)
                    .foregroundStyle(color)
                Text(value)
                    .font(.subheadline.bold())
                    .foregroundStyle(.primary)
            }
            Text(title)
                .font(.system(size: 9))
                .foregroundStyle(.secondary)
        }
        .padding(6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    // MARK: - Lock Screen
    private func accessoryCircularView(_ goal: ReadingGoalWidgetData) -> some View {
        Gauge(value: goal.progress) {
            Image(systemName: "book.fill")
        } currentValueLabel: {
            Text("\(goal.readCount)")
                .font(.headline)
        }
        .gaugeStyle(.accessoryCircular)
        .containerBackground(for: .widget) { Color.clear }
    }

    private func accessoryInlineView(_ goal: ReadingGoalWidgetData) -> some View {
        Text("🎯 \(goal.readCount)/\(goal.goalCount) Kitap (% \(goal.progressPercentage))")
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
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryInline])
    }
}
