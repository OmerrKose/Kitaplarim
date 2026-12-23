//
//  StatisticsBreakdownView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 23.12.2026.
//

import SwiftUI

/// Paper-flat breakdown detail view shared across pages, finished books, ratings, genres, and authors.
struct StatisticsBreakdownView: View {
    let kind: StatisticsBreakdown
    let selectedYear: Int
    let statsVM: StatisticsViewModel
    let books: [Book]

    private var scrollTargetId: String? {
        switch kind {
        case .ratings(let stars): return stars.map { "\($0)" }
        case .genres(let name): return name
        case .authors(let name): return name
        case .pages, .finished: return nil
        }
    }

    var body: some View {
        let groups = statsVM.breakdown(kind, books: books)

        Group {
            if groups.isEmpty {
                KitaplarimEmptyStateView(
                    title: "\(String(selectedYear)) yılında veri yok",
                    systemImage: "books.vertical",
                    description: "\(String(selectedYear)) yılında bu kırılım için henüz kayıt bulunmuyor."
                )
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: AppSpacing.lg) {
                            ForEach(groups) { group in
                                VStack(alignment: .leading, spacing: AppSpacing.sm) {
                                    HStack(alignment: .firstTextBaseline) {
                                        Text(group.title)
                                            .font(AppTypography.cardTitle)
                                            .foregroundStyle(AppColors.textPrimary)
                                        Spacer()
                                        if let subtitle = group.subtitle {
                                            Text(subtitle)
                                                .font(AppTypography.caption)
                                                .foregroundStyle(AppColors.textSecondary)
                                        }
                                    }

                                    Rectangle()
                                        .fill(AppColors.border)
                                        .frame(height: 0.5)

                                    VStack(spacing: 0) {
                                        ForEach(Array(group.books.enumerated()), id: \.element.id) { index, item in
                                            breakdownRow(item)
                                            if index < group.books.count - 1 {
                                                Divider()
                                                    .padding(.leading, 52)
                                            }
                                        }
                                    }
                                }
                                .id(group.id)
                            }
                        }
                        .padding(AppSpacing.md)
                    }
                    .onAppear {
                        if let target = scrollTargetId {
                            proxy.scrollTo(target, anchor: .top)
                        }
                    }
                }
            }
        }
        .paperBackground()
        .navigationTitle(kind.navigationTitle)
        .navigationBarTitleDisplayMode(.inline)
        .transparentNavigationBar()
    }

    private func breakdownRow(_ item: BreakdownBook) -> some View {
        let author = item.book.authors.first ?? ""
        let a11yPct = item.percentageText.map { ", yüzde \($0.replacingOccurrences(of: "%", with: ""))" } ?? ""
        let a11yLabel = [item.book.title, author, item.valueText].filter { !$0.isEmpty }.joined(separator: ", ") + a11yPct

        return NavigationLink {
            BookDetailView(book: item.book)
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 12) {
                    BookCoverView(book: item.book, width: 40, height: 60, shadowRadius: 2)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.book.title)
                            .font(AppTypography.bookTitle)
                            .foregroundStyle(AppColors.textPrimary)
                            .lineLimit(2)
                        if !author.isEmpty {
                            Text(author)
                                .font(AppTypography.caption)
                                .foregroundStyle(AppColors.textSecondary)
                                .lineLimit(1)
                        }
                        if let subtitle = item.subtitle {
                            Text(subtitle)
                                .font(AppTypography.captionSmall)
                                .foregroundStyle(AppColors.primary)
                        }
                    }

                    Spacer(minLength: 8)

                    VStack(alignment: .trailing, spacing: 2) {
                        if !item.valueText.isEmpty {
                            Text(item.valueText)
                                .font(AppTypography.subheadlineBold)
                                .monospacedDigit()
                                .foregroundStyle(AppColors.textPrimary)
                        }
                        if let pct = item.percentageText {
                            Text(pct)
                                .font(AppTypography.captionSmall)
                                .monospacedDigit()
                                .foregroundStyle(AppColors.textSecondary)
                        }
                    }
                }

                if let ratio = item.ratio {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(AppColors.secondarySurface)
                            Capsule()
                                .fill(AppColors.primary)
                                .frame(width: max(ratio > 0 ? 6 : 0, geo.size.width * CGFloat(ratio)))
                        }
                    }
                    .frame(height: 6)
                    .padding(.leading, 52)
                }
            }
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(a11yLabel)
        .accessibilityAddTraits(.isButton)
    }
}
