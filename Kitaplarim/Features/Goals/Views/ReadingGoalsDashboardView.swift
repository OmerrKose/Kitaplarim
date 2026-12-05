//
//  ReadingGoalsDashboardView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.02.2026.
//

import SwiftUI
import SwiftData

struct ReadingGoalsDashboardView: View {
    var isSheet: Bool = false
    @Query private var books: [Book]
    @Query private var dailyLogs: [DailyReadingLog]
    @Query private var sessions: [ReadingSession]
    @AppStorage("dailyPageGoal") private var dailyPageGoal: Int = 0

    @State private var statsVM = StatisticsViewModel()
    @State private var selectedYear: Int = Calendar.current.component(.year, from: Date())
    @State private var yearlyGoal: Int = ReadingGoalStore.defaultGoal

    private var activeYearlyGoalBinding: Binding<Int> {
        Binding(
            get: { yearlyGoal },
            set: { newValue in
                yearlyGoal = newValue
                ReadingGoalStore.setGoal(newValue, for: selectedYear)
                WidgetDataSyncService.shared.sync(books: books, goalsYear: selectedYear, goalTarget: newValue)
            }
        )
    }

    private var availableYears: [Int] {
        let currentYear = Calendar.current.component(.year, from: Date())
        var years = Set<Int>([currentYear, currentYear - 1])
        for book in books {
            if let finishedDate = book.finishedDate {
                years.insert(Calendar.current.component(.year, from: finishedDate))
            }
        }
        return Array(years).sorted(by: >)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: AppSpacing.lg) {
                // ─── Daily Reading Goal & Streak Card ──────────────────────────
                DailyReadingGoalCard(
                    todayPages: statsVM.todayPages,
                    dailyGoal: $dailyPageGoal,
                    streakResult: statsVM.streakResult,
                    last7Days: statsVM.last7DaysBars
                )

                // ─── Reading Goal Card ─────────────────────────────────────────
                ReadingGoalCard(
                    currentYear: selectedYear,
                    currentFinished: statsVM.currentYearFinishedBooks,
                    yearlyGoal: activeYearlyGoalBinding,
                    statusText: statsVM.goalStatusText(
                        current: statsVM.currentYearFinishedBooks,
                        target: activeYearlyGoalBinding.wrappedValue
                    )
                )

                // ─── Reading Streak & Activity Heatmap ─────────────────────────
                ReadingHeatmapView()

                // ─── Summary Links to Dedicated Statistics & Badges Pages ──────
                VStack(spacing: 0) {
                    summaryRow(
                        title: "Aylık Okuma",
                        value: "\(statsVM.currentYearFinishedBooks) kitap · \(statsVM.currentYearPagesRead) sf",
                        icon: "chart.bar.fill"
                    ) {
                        ReadingStatisticsView(
                            selectedYear: $selectedYear,
                            availableYears: availableYears,
                            statsVM: statsVM,
                            initialSection: .monthly
                        )
                    }

                    summaryDivider

                    summaryRow(
                        title: "Türler ve Yazarlar",
                        value: topGenreSummary,
                        icon: "books.vertical.fill"
                    ) {
                        ReadingStatisticsView(
                            selectedYear: $selectedYear,
                            availableYears: availableYears,
                            statsVM: statsVM,
                            initialSection: .genresAndAuthors
                        )
                    }

                    summaryDivider

                    summaryRow(
                        title: "Puanlar",
                        value: ratingSummary,
                        icon: "star.fill"
                    ) {
                        ReadingStatisticsView(
                            selectedYear: $selectedYear,
                            availableYears: availableYears,
                            statsVM: statsVM,
                            initialSection: .ratings
                        )
                    }

                    summaryDivider

                    summaryRow(
                        title: "Rozetler",
                        value: "\(statsVM.badges.filter(\.isUnlocked).count) / \(statsVM.badges.count)",
                        icon: "trophy.fill"
                    ) {
                        ReadingBadgesView(badges: statsVM.badges)
                    }
                }
                .appCardSurface()
            }
            .padding(AppSpacing.md)
        }
        .paperBackground()
        .navigationTitle("Okuma")
        .navigationBarTitleDisplayMode(.inline)
        .transparentNavigationBar()
        .onAppear {
            yearlyGoal = ReadingGoalStore.goal(for: selectedYear)
            updateBookStats()
            updateDailyStats()
        }
        .onChange(of: selectedYear) { _, newYear in
            yearlyGoal = ReadingGoalStore.goal(for: newYear)
            updateBookStats()
        }
        .onChange(of: books) { _, _ in
            updateBookStats()
            // Books' finish and last-read dates also count as reading days for the streak.
            updateDailyStats()
        }
        .onChange(of: dailyLogs) { _, _ in
            updateDailyStats()
        }
        .onChange(of: sessions) { _, _ in
            updateDailyStats()
        }
        .onChange(of: dailyPageGoal) { _, _ in
            updateDailyStats()
        }
        .logViewAppearance("ReadingGoalsDashboardView")
    }

    /// Recomputes the selected year's summary and analytics from the books.
    private func updateBookStats() {
        statsVM.selectedYear = selectedYear
        statsVM.updateYearSummary(from: books)
        statsVM.updateAnalytics(from: books)
    }

    /// Recomputes today's pages, the streak and the last-7-days bars.
    private func updateDailyStats() {
        statsVM.updateDailyAndStreak(
            dailyLogs: dailyLogs,
            sessions: sessions,
            books: books,
            dailyGoal: dailyPageGoal
        )
    }

    // MARK: - Summary Links

    private var topGenreSummary: String {
        if let first = statsVM.topGenres.first {
            return first.name
        }
        return "Henüz yok"
    }

    private var ratingSummary: String {
        guard statsVM.totalRatedBooksCount > 0 else { return "Henüz yok" }
        return String(format: "%.1f ★ · %d kitap", statsVM.averageRating, statsVM.totalRatedBooksCount)
    }

    private var summaryDivider: some View {
        Divider()
            .overlay(AppColors.border.opacity(0.6))
            .padding(.leading, 46)
    }

    private func summaryRow<Destination: View>(
        title: String,
        value: String,
        icon: String,
        @ViewBuilder destination: () -> Destination
    ) -> some View {
        NavigationLink(destination: destination) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(AppColors.primary)
                    .frame(width: 24)

                Text(title)
                    .font(AppTypography.subheadlineBold)
                    .foregroundStyle(AppColors.textPrimary)

                Spacer(minLength: 8)

                Text(value)
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textSecondary)
                    .lineLimit(1)

                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(AppColors.textTertiary)
            }
            .padding(.horizontal, AppSpacing.md)
            .padding(.vertical, 13)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
