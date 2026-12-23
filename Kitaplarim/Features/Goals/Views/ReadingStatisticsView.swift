//
//  ReadingStatisticsView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 05.12.2026.
//

import SwiftUI

/// Dedicated full-width statistics page with a single visual language:
/// year selector in toolbar, single-tone metric tiles, bar-only time series,
/// horizontal bars for categories, and ranked authors list.
struct ReadingStatisticsView: View {
    @Binding var selectedYear: Int
    let availableYears: [Int]
    let statsVM: StatisticsViewModel
    let books: [Book]

    private var hasYearData: Bool {
        statsVM.currentYearFinishedBooks > 0 || statsVM.currentYearPagesRead > 0
    }

    var body: some View {
        Group {
            if !hasYearData {
                KitaplarimEmptyStateView(
                    title: "\(String(selectedYear)) yılında henüz bitirdiğin kitap yok.",
                    systemImage: "chart.bar.xaxis",
                    description: "Bir kitabı tamamladığında yıllık istatistiklerin ve kırılımların burada görünür."
                )
            } else {
                ScrollView {
                    VStack(spacing: AppSpacing.lg) {
                        // 4-Tile Year Metrics (first two open breakdowns)
                        LazyVGrid(
                            columns: [
                                GridItem(.flexible(), spacing: AppSpacing.md),
                                GridItem(.flexible(), spacing: AppSpacing.md)
                            ],
                            spacing: AppSpacing.md
                        ) {
                            NavigationLink(value: StatisticsBreakdown.pages) {
                                DashboardMetricTileView(
                                    title: "Okunan Sayfa",
                                    value: statsVM.currentYearPagesRead.formatted(.number),
                                    unit: "sayfa",
                                    icon: "doc.text.fill",
                                    color: AppColors.primary,
                                    showsChevron: true
                                )
                            }
                            .buttonStyle(.plain)
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel("Okunan sayfa, \(statsVM.currentYearPagesRead.formatted(.number)) sayfa, ayrıntılar")
                            .accessibilityAddTraits(.isButton)

                            NavigationLink(value: StatisticsBreakdown.finished) {
                                DashboardMetricTileView(
                                    title: "Tamamlanan",
                                    value: statsVM.currentYearFinishedBooks.formatted(.number),
                                    unit: "kitap",
                                    icon: "checkmark.seal.fill",
                                    color: AppColors.primary,
                                    showsChevron: true
                                )
                            }
                            .buttonStyle(.plain)
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel("Tamamlanan, \(statsVM.currentYearFinishedBooks.formatted(.number)) kitap, ayrıntılar")
                            .accessibilityAddTraits(.isButton)

                            DashboardMetricTileView(
                                title: "Aylık Ortalama",
                                value: statsVM.averageBooksPerMonth.formatted(.number.precision(.fractionLength(1))),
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

                        // Monthly Reading Chart
                        MonthlyReadingChartSection(
                            selectedYear: selectedYear,
                            monthlyCounts: statsVM.monthlyCounts,
                            monthlyPageCounts: statsVM.monthlyPageCounts
                        )

                        // Top Genres & Authors (shared accordion card)
                        RankedBreakdownSection(
                            title: "En Çok Okunan Türler",
                            subtitle: "Kitapları görmek için bir türe dokun.",
                            icon: "square.grid.2x2.fill",
                            groups: statsVM.topGenres.enumerated().map { idx, g in
                                RankedBreakdownGroup(
                                    id: g.name,
                                    name: g.name,
                                    count: g.count,
                                    dotColor: AppColors.chartSeries[g.paletteIndex % AppColors.chartSeries.count],
                                    rank: idx + 1,
                                    books: g.books
                                )
                            },
                            allBreakdown: .genres(),
                            groupBreakdown: { .genres(scrollTo: $0) }
                        )

                        RankedBreakdownSection(
                            title: "En Çok Okunan Yazarlar",
                            subtitle: "Kitapları görmek için bir yazara dokun.",
                            icon: "person.2.fill",
                            groups: statsVM.topAuthors.enumerated().map { idx, a in
                                RankedBreakdownGroup(
                                    id: a.name,
                                    name: a.name,
                                    count: a.count,
                                    dotColor: nil,
                                    rank: idx + 1,
                                    books: a.books
                                )
                            },
                            allBreakdown: .authors(),
                            groupBreakdown: { .authors(scrollTo: $0) }
                        )

                        // Rating Distribution
                        RatingDistributionSectionView(
                            ratingDistribution: statsVM.ratingDistribution,
                            totalRatedBooksCount: statsVM.totalRatedBooksCount,
                            averageRating: statsVM.averageRating
                        )
                    }
                    .padding(AppSpacing.md)
                }
            }
        }
        .paperBackground()
        .navigationTitle("Okuma İstatistikleri")
        .navigationBarTitleDisplayMode(.inline)
        .transparentNavigationBar()
        .navigationDestination(for: StatisticsBreakdown.self) { kind in
            StatisticsBreakdownView(
                kind: kind,
                selectedYear: selectedYear,
                statsVM: statsVM,
                books: books
            )
        }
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

/// Dedicated achievements/badges collection page separated from statistics.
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
