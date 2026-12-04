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
                // ─── Year Selector Picker ──────────────────────────────────────
                HStack {
                    Text("Yıl Seçimi")
                        .font(.headline)
                        .foregroundStyle(AppColors.primaryText)
                    Spacer()
                    Picker("Yıl", selection: $selectedYear) {
                        ForEach(availableYears, id: \.self) { year in
                            Text(String(year)).tag(year)
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(AppColors.primary)
                }
                .padding(.horizontal, AppSpacing.sm)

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

                // ─── 4-Tile Quick Metrics Grid ─────────────────────────────────
                LazyVGrid(columns: [GridItem(.flexible(), spacing: AppSpacing.md), GridItem(.flexible(), spacing: AppSpacing.md)], spacing: AppSpacing.md) {
                    DashboardMetricTileView(
                        title: "Okunan Sayfa",
                        value: "\(statsVM.currentYearPagesRead)",
                        unit: "sayfa",
                        icon: "doc.text.fill",
                        color: AppColors.primary
                    )
                    DashboardMetricTileView(
                        title: "Tamamlanan",
                        value: "\(statsVM.currentYearFinishedBooks)",
                        unit: "kitap",
                        icon: "checkmark.seal.fill",
                        color: AppColors.success
                    )
                    DashboardMetricTileView(
                        title: "Aylık Ortalama",
                        value: String(format: "%.1f", statsVM.averageBooksPerMonth),
                        unit: "kitap/ay",
                        icon: "calendar.badge.clock",
                        color: AppColors.statusWantToRead
                    )
                    DashboardMetricTileView(
                        title: "Ort. Sayfa Boyutu",
                        value: statsVM.averageBookPages > 0 ? "\(statsVM.averageBookPages)" : "—",
                        unit: "sayfa",
                        icon: "book.pages.fill",
                        color: AppColors.brass
                    )
                }

                // ─── Reading Streak & Activity Heatmap ─────────────────────────
                ReadingHeatmapView()

                // ─── Monthly Reading Chart ─────────────────────────────────────
                MonthlyReadingChartSection(
                    selectedYear: selectedYear,
                    monthlyCounts: statsVM.monthlyCounts,
                    monthlyPageCounts: statsVM.monthlyPageCounts
                )

                // ─── Top Genres Breakdown with Book Reveal ─────────────────────
                TopGenresSectionView(topGenres: statsVM.topGenres)

                // ─── Top Authors Section ───────────────────────────────────────
                TopAuthorsSectionView(topAuthors: statsVM.topAuthors)

                // ─── Rating Distribution Section ───────────────────────────────
                RatingDistributionSectionView(
                    ratingDistribution: statsVM.ratingDistribution,
                    totalRatedBooksCount: statsVM.totalRatedBooksCount,
                    averageRating: statsVM.averageRating
                )

                // ─── Badges & Achievements Section ─────────────────────────────
                BadgesGridSection(badges: statsVM.badges)

            }
            .padding(AppSpacing.md)
        }
        .paperBackground()
        .navigationTitle("Okuma Analizi & Hedefler")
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
}
