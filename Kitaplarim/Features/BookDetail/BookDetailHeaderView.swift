//
//  BookDetailHeaderView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.09.2026.
//

import SwiftUI

struct BookDetailHeaderView: View {
    @Bindable var book: Book
    var scrollOffset: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var coverScale: CGFloat {
        if reduceMotion { return 1.0 }
        if scrollOffset < 0 {
            // Pull-down (overscroll) slightly enlarges the cover (stretchy)
            let overscroll = -scrollOffset
            return 1.0 + min(0.35, overscroll / 320.0)
        } else {
            // On scroll up: cover smoothly scales down (to ~0.45)
            let progress = min(1.0, scrollOffset / 180.0)
            return max(0.45, 1.0 - (progress * 0.55))
        }
    }

    private var coverOpacity: CGFloat {
        if scrollOffset <= 0 { return 1.0 }
        let progress = min(1.0, scrollOffset / 180.0)
        return max(0.0, 1.0 - (progress * 1.15))
    }

    private var coverOffsetY: CGFloat {
        if scrollOffset < 0 {
            return scrollOffset * 0.4
        } else {
            let progress = min(1.0, scrollOffset / 180.0)
            return -progress * 24.0
        }
    }

    var body: some View {
        VStack(spacing: AppSpacing.md) {
            // Large Hero Cover (~240pt tall, aspect correct, rounded, shadow) centered over backdrop
            ZStack {
                RoundedRectangle(cornerRadius: AppRadius.large, style: .continuous)
                    .fill(AppColors.primary.opacity(0.12))
                    .frame(width: 172, height: 252)
                    .blur(radius: 20)
                    .offset(y: 8)

                BookCoverView(
                    book: book,
                    width: 160,
                    height: 240,
                    cornerRadius: 2,
                    shadowRadius: 16,
                    shadowY: 8,
                    statusRibbon: book.status
                )
            }
            .scaleEffect(coverScale)
            .opacity(coverOpacity)
            .offset(y: coverOffsetY)
            .padding(.top, AppSpacing.sm)
            // Title, Author & Tactile Rating Pill
            VStack(spacing: 8) {
                Text(book.title)
                    .font(AppTypography.display)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .lineSpacing(2)
                    .foregroundStyle(AppColors.primaryText)
                    .padding(.horizontal, AppSpacing.screenHorizontal)

                if !book.authors.isEmpty {
                    Text(book.authors.joined(separator: ", "))
                        .font(AppTypography.bookAuthor)
                        .foregroundStyle(AppColors.primary)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .padding(.horizontal, AppSpacing.screenHorizontal)
                }

                // Interactive Rating Pill (Apple Books / StoryGraph style)
                HStack(spacing: 8) {
                    StarRatingView(rating: Binding(
                        get: { book.rating ?? 0 },
                        set: {
                            book.rating = $0 == book.rating ? nil : $0
                            book.updatedAt = Date()
                        }
                    ))

                    if let rating = book.rating, rating > 0 {
                        Text("\(rating)/5")
                            .font(.system(.caption, design: .rounded).weight(.bold))
                            .monospacedDigit()
                            .foregroundStyle(AppColors.textSecondary)
                    } else {
                        Text("Puanla")
                            .font(AppTypography.captionSmall)
                            .foregroundStyle(AppColors.textTertiary)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(AppColors.card)
                .clipShape(Capsule())
                .appCapsuleBorder()
                .padding(.top, 2)
            }

            // Horizontally Scrollable Apple Books–Style Metadata Strip
            if !summaryItems.isEmpty {
                ViewThatFits(in: .horizontal) {
                    // 1) If all items fit comfortably without truncation, center them in a single card strip
                    summaryStripRow(isScrollable: false)
                        .padding(.horizontal, AppSpacing.screenHorizontal)

                    // 2) Otherwise make the strip horizontally scrollable so items never squash or clip
                    ScrollView(.horizontal, showsIndicators: false) {
                        summaryStripRow(isScrollable: true)
                            .padding(.horizontal, AppSpacing.screenHorizontal)
                    }
                }
                .padding(.top, 2)
            }
        }
    }

    private func summaryStripRow(isScrollable: Bool) -> some View {
        HStack(spacing: 0) {
            ForEach(Array(summaryItems.enumerated()), id: \.offset) { index, item in
                VStack(spacing: 4) {
                    HStack(spacing: 3) {
                        Image(systemName: item.icon)
                            .font(.caption2.bold())
                            .foregroundStyle(AppColors.primary)
                        Text(item.label.uppercased())
                            .font(.caption2.bold())
                            .tracking(0.3)
                            .foregroundStyle(AppColors.textTertiary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }

                    Text(item.value)
                        .font(.system(.subheadline, design: .rounded, weight: .bold))
                        .foregroundStyle(AppColors.textPrimary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .minimumScaleFactor(0.85)
                        .frame(maxWidth: isScrollable ? 135 : 150)
                }
                .padding(.vertical, 10)
                .padding(.horizontal, isScrollable ? 14 : 10)
                .frame(minWidth: isScrollable ? 82 : nil, maxWidth: isScrollable ? nil : .infinity)

                if index < summaryItems.count - 1 {
                    Divider()
                        .frame(height: 26)
                }
            }
        }
        .background(AppColors.card)
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
        .appSubtleBorder(radius: AppRadius.card)
        .appShadow(AppShadow.subtle)
    }

    private var summaryItems: [(icon: String, label: String, value: String)] {
        var items: [(icon: String, label: String, value: String)] = []
        if let pages = book.pageCount, pages > 0 {
            items.append(("book.pages.fill", "Sayfa", "\(pages) sf"))
        }
        if let genre = book.genre ?? book.categories?.first, !genre.isEmpty {
            let cleanGenre = genre.components(separatedBy: "/").first?.trimmingCharacters(in: .whitespaces) ?? genre
            if !cleanGenre.isEmpty {
                items.append(("tag.fill", "Tür", cleanGenre))
            }
        }
        if let publisher = book.publisher, !publisher.isEmpty {
            items.append(("building.columns.fill", "Yayınevi", publisher))
        }
        if let date = book.publishedDate, !date.isEmpty {
            items.append(("calendar", "Yayın", String(date.prefix(4))))
        }
        if let series = book.series?.trimmingCharacters(in: .whitespacesAndNewlines), !series.isEmpty {
            let seriesVal = SeriesOrder.formatDisplay(series: series, seriesNumber: book.seriesNumber)
            items.append(("books.vertical.fill", "Seri", seriesVal))
        }
        if let translator = book.translators?.first, !translator.isEmpty {
            items.append(("person.2.fill", "Çeviri", translator))
        }
        return items
    }
}
