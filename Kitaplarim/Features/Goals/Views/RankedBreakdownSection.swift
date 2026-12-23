//
//  RankedBreakdownSection.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 23.12.2026.
//

import SwiftUI

struct RankedBreakdownGroup: Identifiable {
    let id: String
    let name: String
    let count: Int
    let dotColor: Color?
    let rank: Int
    let books: [Book]
}

/// Shared accordion card for Top Genres and Top Authors (max 5 groups, 1 expanded at a time, max 3 preview books).
struct RankedBreakdownSection: View {
    let title: String
    let subtitle: String
    let icon: String
    let groups: [RankedBreakdownGroup]
    let allBreakdown: StatisticsBreakdown
    let groupBreakdown: (String) -> StatisticsBreakdown

    @State private var expandedGroupId: String? = nil
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if !groups.isEmpty {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(AppTypography.cardTitle)
                            .foregroundStyle(AppColors.primaryText)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                        Text(subtitle)
                            .font(.caption)
                            .foregroundStyle(AppColors.secondaryText)
                    }
                    Spacer(minLength: 8)
                    NavigationLink(value: ReadingRoute.breakdown(allBreakdown)) {
                        HStack(spacing: 3) {
                            Text("Tümü")
                                .font(AppTypography.captionBold)
                            Image(systemName: "chevron.right")
                                .font(.caption2.weight(.semibold))
                        }
                        .foregroundStyle(AppColors.primary)
                        .padding(.vertical, 4)
                    }
                    .buttonStyle(.plain)
                }

                VStack(spacing: 12) {
                    ForEach(groups.prefix(5)) { group in
                        let isExpanded = expandedGroupId == group.id
                        VStack(alignment: .leading, spacing: 8) {
                            Button {
                                withAnimation(AppAnimation.adaptive(.spring(response: 0.3), reduceMotion: reduceMotion)) {
                                    expandedGroupId = isExpanded ? nil : group.id
                                }
                                HapticManager.selection()
                            } label: {
                                HStack {
                                    if let color = group.dotColor {
                                        Circle()
                                            .fill(color)
                                            .frame(width: 10, height: 10)
                                    } else {
                                        Text("\(group.rank)")
                                            .font(.caption.bold())
                                            .monospacedDigit()
                                            .foregroundStyle(AppColors.tertiaryText)
                                            .frame(width: 20, alignment: .leading)
                                    }
                                    Text(group.name)
                                        .font(.subheadline.bold())
                                        .foregroundStyle(AppColors.primaryText)
                                        .lineLimit(1)
                                    Spacer()
                                    Text("\(group.count) kitap")
                                        .font(.subheadline)
                                        .monospacedDigit()
                                        .foregroundStyle(AppColors.secondaryText)
                                    Image(systemName: "chevron.down")
                                        .font(.caption2.bold())
                                        .foregroundStyle(AppColors.tertiaryText)
                                        .rotationEffect(.degrees(isExpanded ? 180 : 0))
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)

                            if isExpanded {
                                VStack(alignment: .leading, spacing: 8) {
                                    Divider()
                                    ForEach(Array(group.books.prefix(3))) { book in
                                        NavigationLink(value: ReadingRoute.book(book)) {
                                            HStack(spacing: 10) {
                                                BookCoverView(book: book, width: 32, height: 48, shadowRadius: 2)
                                                VStack(alignment: .leading, spacing: 2) {
                                                    Text(book.title)
                                                        .font(.caption.bold())
                                                        .foregroundStyle(AppColors.primaryText)
                                                        .lineLimit(1)
                                                    if let author = book.authors.first {
                                                        Text(author)
                                                            .font(.caption2)
                                                            .foregroundStyle(AppColors.secondaryText)
                                                            .lineLimit(1)
                                                    }
                                                }
                                                Spacer()
                                                if let p = book.pageCount, p > 0 {
                                                    Text("\(p.formatted(.number)) sayfa")
                                                        .font(.caption2)
                                                        .monospacedDigit()
                                                        .foregroundStyle(AppColors.secondaryText)
                                                }
                                            }
                                            .padding(.vertical, 3)
                                        }
                                        .buttonStyle(.plain)
                                    }

                                    if group.books.count > 3 {
                                        NavigationLink(value: ReadingRoute.breakdown(groupBreakdown(group.id))) {
                                            HStack(spacing: 4) {
                                                Text("Tümünü gör (\(group.books.count))")
                                                    .font(AppTypography.captionBold)
                                                Image(systemName: "chevron.right")
                                                    .font(.caption2.weight(.semibold))
                                            }
                                            .foregroundStyle(AppColors.primary)
                                            .padding(.top, 2)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                .padding(.leading, 18)
                                .transition(reduceMotion ? .opacity : .opacity.combined(with: .move(edge: .top)))
                            }
                        }
                        if group.id != groups.prefix(5).last?.id {
                            Divider()
                        }
                    }
                }
            }
            .appCardStyle()
        }
    }
}
