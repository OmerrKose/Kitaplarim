//
//  ReadingHeatmapView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 06.09.2026.
//

import SwiftUI
import SwiftData

struct ReadingHeatmapView: View {
    @Query(sort: \ReadingSession.date, order: .reverse) private var sessions: [ReadingSession]
    @Query(sort: \Book.finishedDate, order: .reverse) private var books: [Book]

    @State private var selectedDay: HeatmapDay? = nil

    private static var dayFormatter: DateFormatter { AppDateFormatters.isoDate }

    private struct HeatmapDay: Identifiable {
        var id: String { dateString }
        let date: Date
        let dateString: String
        let dayNumber: Int
        let pagesRead: Int
        let isToday: Bool
    }

    private var daysData: [HeatmapDay] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        var days = [HeatmapDay]()

        // Build a lookup map of day -> total pages
        var pagesPerDay: [String: Int] = [:]
        let formatter = Self.dayFormatter

        for s in sessions {
            let key = formatter.string(from: s.date)
            pagesPerDay[key, default: 0] += s.pagesRead
        }

        // Also add finished books pages if no session was explicitly logged for that day
        for b in books {
            if let fDate = b.finishedDate {
                let key = formatter.string(from: fDate)
                if pagesPerDay[key] == nil {
                    pagesPerDay[key] = b.pageCount ?? 0
                }
            }
        }

        // Last 28 days (4 full weeks)
        for offset in (0..<28).reversed() {
            if let d = calendar.date(byAdding: .day, value: -offset, to: today) {
                let key = formatter.string(from: d)
                let pages = pagesPerDay[key] ?? 0
                let dayNum = calendar.component(.day, from: d)
                days.append(HeatmapDay(
                    date: d,
                    dateString: key,
                    dayNumber: dayNum,
                    pagesRead: pages,
                    isToday: calendar.isDateInToday(d)
                ))
            }
        }
        return days
    }

    private var currentStreak: Int {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let formatter = Self.dayFormatter

        var activeDays = Set<String>()
        for s in sessions where s.pagesRead > 0 {
            activeDays.insert(formatter.string(from: s.date))
        }
        for b in books {
            if let fDate = b.finishedDate {
                activeDays.insert(formatter.string(from: fDate))
            }
        }

        var streak = 0
        var checkDate = today

        // If not read today yet, check if read yesterday to maintain streak
        let todayKey = formatter.string(from: today)
        if !activeDays.contains(todayKey) {
            if let yesterday = calendar.date(byAdding: .day, value: -1, to: today) {
                let yKey = formatter.string(from: yesterday)
                if !activeDays.contains(yKey) {
                    return 0
                }
                checkDate = yesterday
            }
        }

        while true {
            let key = formatter.string(from: checkDate)
            if activeDays.contains(key) {
                streak += 1
                guard let prev = calendar.date(byAdding: .day, value: -1, to: checkDate) else { break }
                checkDate = prev
            } else {
                break
            }
        }
        return streak
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Header: Title & Streak Badge
            HStack {
                Label {
                    Text("Okuma Alışkanlığı (Son 28 Gün)")
                        .font(AppTypography.cardTitle)
                        .foregroundStyle(AppColors.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                } icon: {
                    Image(systemName: "flame.fill")
                        .foregroundStyle(.orange)
                }

                Spacer()

                HStack(spacing: 4) {
                    Image(systemName: "flame.fill")
                        .font(.caption2.bold())
                        .foregroundStyle(.white)
                    Text("\(currentStreak) Gün Seri")
                        .font(.caption2.bold())
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(currentStreak > 0 ? Color.orange : Color.secondary)
                .clipShape(Capsule())
            }

            // 7 Columns Grid representing 4 weeks
            let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)

            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(daysData) { day in
                    ZStack {
                        RoundedRectangle(cornerRadius: AppRadius.sm, style: .continuous)
                            .fill(colorForPages(day.pagesRead))
                            .aspectRatio(1, contentMode: .fit)
                            .overlay(
                                RoundedRectangle(cornerRadius: AppRadius.sm, style: .continuous)
                                    .stroke(day.isToday ? AppColors.primary : Color.clear, lineWidth: 2)
                            )

                        Text("\(day.dayNumber)")
                            .font(.system(size: 10, weight: day.isToday ? .bold : .medium))
                            .foregroundStyle(day.pagesRead > 15 ? Color.white : (day.pagesRead > 0 ? Color.primary : Color.secondary.opacity(0.8)))
                    }
                    .onTapGesture {
                        withAnimation(.spring(response: 0.25)) {
                            if selectedDay?.id == day.id {
                                selectedDay = nil
                            } else {
                                selectedDay = day
                            }
                        }
                    }
                }
            }

            // Selected Day Info Tooltip
            if let selected = selectedDay {
                HStack {
                    Image(systemName: "info.circle.fill")
                        .foregroundStyle(AppColors.primary)
                        .font(.caption.bold())
                    Text(selected.pagesRead > 0 ? "\(selected.pagesRead) sayfa okundu" : "Okuma kaydedilmedi")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(AppColors.primary.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: AppRadius.sm, style: .continuous))
                .transition(.opacity.combined(with: .scale(scale: 0.95)))
            }

            // Legend Footer
            HStack(spacing: 8) {
                Text("Daha Az")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)

                RoundedRectangle(cornerRadius: AppRadius.xs, style: .continuous)
                    .fill(Color.gray.opacity(0.15))
                    .frame(width: 12, height: 12)
                RoundedRectangle(cornerRadius: AppRadius.xs, style: .continuous)
                    .fill(AppColors.primary.opacity(0.35))
                    .frame(width: 12, height: 12)
                RoundedRectangle(cornerRadius: AppRadius.xs, style: .continuous)
                    .fill(AppColors.primary.opacity(0.65))
                    .frame(width: 12, height: 12)
                RoundedRectangle(cornerRadius: AppRadius.xs, style: .continuous)
                    .fill(AppColors.primary)
                    .frame(width: 12, height: 12)

                Text("Daha Çok")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)

                Spacer()
            }
        }
        .padding(16)
        .background(AppColors.card)
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
        .appSubtleBorder(radius: AppRadius.card)
        .appShadow(AppShadow.subtle)
    }

    private func colorForPages(_ pages: Int) -> Color {
        if pages == 0 {
            return Color.gray.opacity(0.12)
        } else if pages <= 15 {
            return AppColors.primary.opacity(0.35)
        } else if pages <= 40 {
            return AppColors.primary.opacity(0.65)
        } else {
            return AppColors.primary
        }
    }
}
