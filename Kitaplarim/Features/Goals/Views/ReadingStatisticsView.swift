//
//  ReadingStatisticsView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 05.12.2026.
//

import SwiftUI

enum ReadingStatisticsFocusSection: String, Hashable {
    case monthly
    case genresAndAuthors
    case ratings
}

/// Dedicated full-width statistics page with a single visual language (T-17):
/// year selector in toolbar, single-tone metric tiles, bar-only time series,
/// horizontal bars for categories, and ranked authors list.
struct ReadingStatisticsView: View {
    @Binding var selectedYear: Int
    let availableYears: [Int]
    let statsVM: StatisticsViewModel
    var initialSection: ReadingStatisticsFocusSection = .monthly

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: AppSpacing.lg) {
                    // ─── 4-Tile Year Metrics (unified primary green accent) ──────
                    LazyVGrid(
                        columns: [
                            GridItem(.flexible(), spacing: AppSpacing.md),
                            GridItem(.flexible(), spacing: AppSpacing.md)
                        ],
                        spacing: AppSpacing.md
                    ) {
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
                            color: AppColors.primary
                        )
                        DashboardMetricTileView(
                            title: "Aylık Ortalama",
                            value: String(format: "%.1f", statsVM.averageBooksPerMonth),
                            unit: "kitap/ay",
                            icon: "calendar.badge.clock",
                            color: AppColors.primary
                        )
                        DashboardMetricTileView(
                            title: "Ort. Sayfa Boyutu",
                            value: statsVM.averageBookPages > 0 ? "\(statsVM.averageBookPages)" : "—",
                            unit: "sayfa",
                            icon: "book.pages.fill",
                            color: AppColors.primary
                        )
                    }

                    // ─── Monthly Reading Bar Chart (full width, 260pt) ───────────
                    MonthlyReadingChartSection(
                        selectedYear: selectedYear,
                        monthlyCounts: statsVM.monthlyCounts,
                        monthlyPageCounts: statsVM.monthlyPageCounts
                    )
                    .id(ReadingStatisticsFocusSection.monthly)

                    // ─── Top Genres & Authors ────────────────────────────────────
                    TopGenresSectionView(topGenres: statsVM.topGenres)
                        .id(ReadingStatisticsFocusSection.genresAndAuthors)

                    TopAuthorsSectionView(topAuthors: statsVM.topAuthors)

                    // ─── Rating Distribution (matching horizontal bar language) ──
                    RatingDistributionSectionView(
                        ratingDistribution: statsVM.ratingDistribution,
                        totalRatedBooksCount: statsVM.totalRatedBooksCount,
                        averageRating: statsVM.averageRating
                    )
                    .id(ReadingStatisticsFocusSection.ratings)
                }
                .padding(AppSpacing.md)
            }
            .onAppear {
                if initialSection != .monthly {
                    proxy.scrollTo(initialSection, anchor: .top)
                }
            }
        }
        .paperBackground()
        .navigationTitle("Okuma İstatistikleri")
        .navigationBarTitleDisplayMode(.inline)
        .transparentNavigationBar()
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Picker("Yıl", selection: $selectedYear) {
                        ForEach(availableYears, id: \.self) { year in
                            Text(String(year)).tag(year)
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(String(selectedYear))
                            .font(AppTypography.subheadlineBold)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .foregroundStyle(AppColors.primary)
                }
                .accessibilityLabel("Yıl seçimi, \(selectedYear)")
            }
        }
    }
}

/// Dedicated achievements/badges collection page separated from statistics (T-17).
struct ReadingBadgesView: View {
    let badges: [Badge]

    var body: some View {
        ScrollView {
            BadgesGridSection(badges: badges)
                .padding(AppSpacing.md)
        }
        .paperBackground()
        .navigationTitle("Rozetler")
        .navigationBarTitleDisplayMode(.inline)
        .transparentNavigationBar()
    }
}
