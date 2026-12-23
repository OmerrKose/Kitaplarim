//
//  ReadingGoalsDashboardView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.02.2026.
//

import Charts
import SwiftUI
import SwiftData

struct ReadingGoalsDashboardView: View {
    var isSheet: Bool = false
    @Environment(\.modelContext) private var modelContext
    @Query private var books: [Book]
    @Query private var dailyLogs: [DailyReadingLog]
    @Query private var sessions: [ReadingSession]
    @AppStorage("dailyPageGoal") private var dailyPageGoal: Int = 0

    @State private var statsVM = StatisticsViewModel()
    @State private var selectedYear: Int = Calendar.current.component(.year, from: Date())
    @State private var yearlyGoal: Int = ReadingGoalStore.defaultGoal
    #if DEBUG
    @State private var debugShowStats = false
    @State private var debugBreakdown: StatisticsBreakdown? = nil
    @State private var debugShowBadges = false
    @State private var debugShowDailyGoal = false
    #endif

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

    @AppStorage("selectedTab") private var selectedTab: AppTab = .library

    private var hasAnyReadingActivity: Bool {
        !sessions.isEmpty
            || !dailyLogs.isEmpty
            || books.contains(where: { $0.status == .read || $0.status == .reading })
    }

    var body: some View {
        dashboardContent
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
        #if DEBUG
        .navigationDestination(isPresented: $debugShowStats) {
            ReadingStatisticsView(
                selectedYear: $selectedYear,
                availableYears: availableYears,
                statsVM: statsVM,
                books: books
            )
        }
        .navigationDestination(item: $debugBreakdown) { kind in
            StatisticsBreakdownView(
                kind: kind,
                selectedYear: selectedYear,
                statsVM: statsVM,
                books: books
            )
        }
        .navigationDestination(isPresented: $debugShowBadges) {
            ReadingBadgesView(badges: statsVM.badges)
        }
        .sheet(isPresented: $debugShowDailyGoal) {
            EditDailyGoalSheet(dailyGoal: $dailyPageGoal)
                .appColorScheme()
        }
        .task {
            guard let route = DebugRoute.current else { return }
            updateBookStats()
            switch route {
            case "stats":
                debugShowStats = true
            case "statsPages":
                debugBreakdown = .pages
            case "statsRatings":
                debugBreakdown = .ratings()
            case "badges":
                debugShowBadges = true
            case "dailyGoal":
                debugShowDailyGoal = true
            default:
                break
            }
        }
        #endif
        .logViewAppearance("ReadingGoalsDashboardView")
    }

    /// Recomputes the selected year's summary and analytics from the books.
    private func updateBookStats() {
        statsVM.selectedYear = selectedYear
        statsVM.updateYearSummary(from: books)
        statsVM.updateAnalytics(from: books)
        statsVM.syncBadgeUnlocks(books: books, context: modelContext)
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

    // MARK: - Dashboard Content

    @ViewBuilder
    private var dashboardContent: some View {
        if !hasAnyReadingActivity {
            KitaplarimEmptyStateView(
                title: "Henüz okuma verisi yok",
                systemImage: "chart.bar.xaxis",
                description: "Okuduklarını, serilerini ve yıllık hedefini burada takip edersin. Kitaplığından bir kitap seçip okumaya başla."
            ) {
                EmptyStateActionButton(title: "Kitaplığa Git", systemImage: "books.vertical") {
                    selectedTab = .library
                }
            }
        } else {
            ScrollView {
                VStack(spacing: AppSpacing.lg) {
                    // Daily Reading Goal & Streak Card
                    DailyReadingGoalCard(
                        todayPages: statsVM.todayPages,
                        dailyGoal: $dailyPageGoal,
                        streakResult: statsVM.streakResult,
                        last7Days: statsVM.last7DaysBars
                    )

                    // Reading Goal Card
                    ReadingGoalCard(
                        currentYear: selectedYear,
                        currentFinished: statsVM.currentYearFinishedBooks,
                        yearlyGoal: activeYearlyGoalBinding,
                        statusText: statsVM.goalStatusText(
                            current: statsVM.currentYearFinishedBooks,
                            target: activeYearlyGoalBinding.wrappedValue
                        )
                    )

                    // Reading Streak & Activity Heatmap
                    ReadingHeatmapView()

                    // Single Statistics Preview Card & Badges Row
                    NavigationLink {
                        ReadingStatisticsView(
                            selectedYear: $selectedYear,
                            availableYears: availableYears,
                            statsVM: statsVM,
                            books: books
                        )
                    } label: {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 10) {
                                Image(systemName: "chart.bar.fill")
                                    .symbolRenderingMode(.monochrome)
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(AppColors.primary)

                                Text("İstatistikler")
                                    .font(AppTypography.cardTitle)
                                    .foregroundStyle(AppColors.textPrimary)

                                Spacer()

                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(AppColors.textTertiary)
                            }

                            miniCumulativeChart

                            Text(statisticsSummary)
                                .font(AppTypography.caption)
                                .foregroundStyle(AppColors.textSecondary)
                                .lineLimit(1)
                        }
                        .appCardStyle()
                    }
                    .buttonStyle(.plain)

                    NavigationLink {
                        ReadingBadgesView(badges: statsVM.badges)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "trophy.fill")
                                .symbolRenderingMode(.monochrome)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(AppColors.primary)
                                .frame(width: 24)

                            Text("Rozetler")
                                .font(AppTypography.subheadlineBold)
                                .foregroundStyle(AppColors.textPrimary)

                            Spacer(minLength: 8)

                            let unlockedCount = statsVM.badges.filter(\.isUnlocked).count
                            Text("\(unlockedCount) / \(statsVM.badges.count)")
                                .font(AppTypography.caption)
                                .foregroundStyle(AppColors.textSecondary)
                                .monospacedDigit()

                            Image(systemName: "chevron.right")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(AppColors.textTertiary)
                        }
                        .padding(.horizontal, AppSpacing.md)
                        .padding(.vertical, 14)
                        .appCardSurface()
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(AppSpacing.md)
            }
        }
    }

    // MARK: - Mini Preview Chart

    private var miniCumulativeChart: some View {
        let comparison = statsVM.cumulativeComparison
        let prevLabel = String(comparison.previousYear)
        let currLabel = String(comparison.selectedYear)
        return Chart {
            if comparison.hasPreviousYearData {
                ForEach(comparison.previousSeries) { item in
                    LineMark(
                        x: .value("Ay", item.monthName),
                        y: .value("Kitap", item.cumulativeBooks),
                        series: .value("Yıl", prevLabel)
                    )
                    .foregroundStyle(AppColors.textTertiary)
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                    .interpolationMethod(.monotone)
                }
            }
            ForEach(comparison.currentSeries) { item in
                LineMark(
                    x: .value("Ay", item.monthName),
                    y: .value("Kitap", item.cumulativeBooks),
                    series: .value("Yıl", currLabel)
                )
                .foregroundStyle(AppColors.primary)
                .lineStyle(StrokeStyle(lineWidth: 2))
                .interpolationMethod(.monotone)
            }
        }
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .frame(height: 44)
    }

    // MARK: - Summary Text

    private var statisticsSummary: String {
        let pagesText = statsVM.currentYearPagesRead.formatted(.number)
        let base = "\(statsVM.currentYearFinishedBooks) kitap · \(pagesText) sayfa"
        guard statsVM.totalRatedBooksCount > 0 else { return base }
        let avgText = statsVM.averageRating.formatted(.number.precision(.fractionLength(1)))
        return "\(base) · ort. \(avgText)★"
    }
}
