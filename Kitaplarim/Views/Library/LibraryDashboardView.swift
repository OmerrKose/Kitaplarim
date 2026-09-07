//
//  LibraryDashboardView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.09.2026.
//

import SwiftUI
import Charts

struct LibraryDashboardView: View {
    let readingBooks: [Book]
    let allQuotes: [(quote: BookQuote, book: Book)]
    let statsVM: StatisticsViewModel
    let readingGoal: Int
    let onSelectBook: (Book) -> Void
    let onStartSession: (Book) -> Void
    let onOpenAnalytics: () -> Void

    @AppStorage("showHomeReadingHero") private var showHomeReadingHero: Bool = true
    @AppStorage("showHomeGoalCard") private var showHomeGoalCard: Bool = true
    @AppStorage("showHomeQuoteCard") private var showHomeQuoteCard: Bool = true
    @AppStorage("homeMiniChartMetric") private var homeMiniChartMetric: String = "pages"
    @AppStorage("homeSectionOrderJson") private var sectionOrderJson: String = ""

    private var dashboardSections: [HomeDashboardSection] {
        if let data = sectionOrderJson.data(using: .utf8),
           let decoded = try? JSONDecoder().decode([HomeDashboardSection].self, from: data),
           !decoded.isEmpty {
            return decoded
        }
        return HomeDashboardSection.allCases
    }

    var body: some View {
        VStack(spacing: AppSpacing.md) {
            ForEach(dashboardSections) { section in
                switch section {
                case .currentlyReading:
                    if showHomeReadingHero && !readingBooks.isEmpty {
                        CurrentlyReadingHeroView(
                            readingBooks: readingBooks,
                            onSelectBook: onSelectBook,
                            onStartSession: onStartSession
                        )
                    }

                case .readingGoals:
                    if showHomeGoalCard {
                        readingGoalMiniCard
                    }

                case .featuredQuote:
                    if showHomeQuoteCard && !allQuotes.isEmpty {
                        featuredQuoteCard
                    }

                case .categoryLibrary:
                    EmptyView()
                }
            }
        }
    }

    // MARK: - Reading Goal Mini Card
    private var readingGoalMiniCard: some View {
        Button {
            onOpenAnalytics()
        } label: {
            VStack(spacing: 12) {
                HStack(spacing: 16) {
                    // Circular Progress
                    ZStack {
                        Circle()
                            .stroke(AppColors.primary.opacity(0.12), lineWidth: 5)
                            .frame(width: 48, height: 48)

                        let currentYearRead = statsVM.currentYearFinishedBooks
                        let goalRatio = readingGoal > 0 ? min(1.0, Double(currentYearRead) / Double(readingGoal)) : 0.0

                        Circle()
                            .trim(from: 0, to: goalRatio)
                            .stroke(
                                AppColors.primary,
                                style: StrokeStyle(lineWidth: 5, lineCap: .round)
                            )
                            .rotationEffect(.degrees(-90))
                            .frame(width: 48, height: 48)

                        Text("%\(Int(goalRatio * 100))")
                            .font(AppTypography.statusBadgeSmall)
                            .foregroundStyle(AppColors.primary)
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        HStack {
                            Text("\(Calendar.current.component(.year, from: Date())) Okuma Hedefi")
                                .font(AppTypography.subheadlineBold)
                                .foregroundStyle(AppColors.textPrimary)
                            Spacer()
                            HStack(spacing: 4) {
                                Text("Analiz")
                                Image(systemName: "chevron.right")
                            }
                            .font(AppTypography.captionBold)
                            .foregroundStyle(AppColors.primary)
                        }

                        Text("\(statsVM.currentYearFinishedBooks) / \(readingGoal) Kitap • \(statsVM.currentYearPagesRead) Sayfa")
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColors.textSecondary)
                    }
                }
            }
            .padding(AppSpacing.cardPadding)
            .background(AppColors.card)
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.large, style: .continuous))
            .appSubtleBorder(radius: AppRadius.large)
            .appShadow(AppShadow.subtle)
            .padding(.horizontal, AppSpacing.md)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Featured Quote Card
    private var featuredQuoteCard: some View {
        Group {
            if let item = allQuotes.first {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Label("Öne Çıkan Alıntı", systemImage: "quote.opening")
                            .font(AppTypography.captionBold)
                            .foregroundStyle(AppColors.primary)
                        Spacer()
                    }

                    Text("“\(item.quote.text)”")
                        .font(AppTypography.subheadline)
                        .italic()
                        .foregroundStyle(AppColors.textPrimary)
                        .lineLimit(3)

                    HStack {
                        Text(item.book.title)
                            .font(AppTypography.captionBold)
                            .foregroundStyle(AppColors.textSecondary)
                        Spacer()
                        if let p = item.quote.pageNumber {
                            Text("sf. \(p)")
                                .font(AppTypography.captionSmall)
                                .foregroundStyle(AppColors.textTertiary)
                        }
                    }
                }
                .padding(AppSpacing.cardPadding)
                .background(AppColors.card)
                .clipShape(RoundedRectangle(cornerRadius: AppRadius.large, style: .continuous))
                .appSubtleBorder(radius: AppRadius.large)
                .appShadow(AppShadow.subtle)
                .padding(.horizontal, AppSpacing.md)
            }
        }
    }
}
