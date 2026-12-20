//
//  BookDetailHeaderView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.09.2026.
//

import SwiftUI

struct BookDetailHeaderView: View {
    @Bindable var book: Book
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let shouldReduceMotion = reduceMotion
        let topPadding = AppSpacing.sm
        let collapseDistance = BookDetailCollapseMath.coverCollapseDistance
        VStack(spacing: AppSpacing.md) {
            // Large Hero Cover (~240pt tall, aspect correct, rounded, shadow) centered over backdrop
            ZStack {
                RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous)
                    .fill(AppColors.primary.opacity(0.12))
                    .frame(width: 172, height: 252)
                    .blur(radius: 20)
                    .offset(y: 8)

                BookCoverView(
                    book: book,
                    width: 160,
                    height: 240,
                    cornerRadius: AppRadius.cover,
                    shadowRadius: 16,
                    shadowY: 8,
                    statusRibbon: book.status
                )
            }
            .visualEffect { content, proxy in
                let minY = proxy.frame(in: .scrollView).minY
                let effectiveScroll = max(-240.0, topPadding - minY)
                let scale: CGFloat
                if shouldReduceMotion {
                    scale = 1.0
                } else if effectiveScroll < 0 {
                    scale = 1.0 + min(0.35, (-effectiveScroll) / 320.0)
                } else {
                    let progress = min(1.0, effectiveScroll / collapseDistance)
                    scale = max(0.45, 1.0 - (progress * 0.55))
                }

                let opacity: CGFloat
                if effectiveScroll <= 0 {
                    opacity = 1.0
                } else {
                    let progress = min(1.0, effectiveScroll / collapseDistance)
                    opacity = max(0.0, 1.0 - (progress * 1.15))
                }

                let offsetY: CGFloat
                if effectiveScroll < 0 {
                    offsetY = effectiveScroll * 0.4
                } else {
                    let progress = min(1.0, effectiveScroll / collapseDistance)
                    offsetY = -progress * 24.0
                }

                return content
                    .scaleEffect(scale)
                    .opacity(opacity)
                    .offset(y: offsetY)
            }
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
                            book.rating = $0 > 0 ? $0 : nil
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
                    summaryStripCard
                        .padding(.horizontal, AppSpacing.screenHorizontal)

                    // 2) Otherwise make the strip horizontally scrollable with aligned items
                    ScrollView(.horizontal, showsIndicators: false) {
                        summaryStripCard
                            .scrollTargetLayout()
                    }
                    .contentMargins(.horizontal, 16, for: .scrollContent)
                    .scrollTargetBehavior(.viewAligned)
                }
                .padding(.top, 2)
            }
        }
    }

    private var summaryStripCard: some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(Array(summaryItems.enumerated()), id: \.element.id) { index, item in
                summaryItemCell(item: item, isLast: index == summaryItems.count - 1)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .appCardSurface()
    }

    private func summaryItemCell(item: SummaryItem, isLast: Bool) -> some View {
        VStack(spacing: 4) {
            Text(item.label)
                .font(AppTypography.smallCaps)
                .tracking(AppTypography.smallCapsTracking)
                .textCase(.uppercase)
                .foregroundStyle(AppColors.textTertiary)
                .lineLimit(1)

            Text(item.value)
                .font(.system(.subheadline, design: .rounded, weight: .bold))
                .foregroundStyle(AppColors.textPrimary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
                .minimumScaleFactor(0.85)
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 6)
        .frame(width: 120)
        .frame(maxHeight: .infinity, alignment: .top)
        .overlay(alignment: .trailing) {
            if !isLast {
                Rectangle()
                    .fill(AppColors.border)
                    .frame(width: 0.5)
                    .padding(.vertical, 8)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(item.label): \(item.value)")
    }

    private struct SummaryItem: Identifiable {
        let id: String
        let label: String
        let value: String
    }

    private var summaryItems: [SummaryItem] {
        var items: [SummaryItem] = []
        if let pages = book.pageCount, pages > 0 {
            items.append(SummaryItem(id: "pages", label: "Sayfa", value: "\(pages.formatted(.number)) sayfa"))
        }
        if let publisher = book.publisher, !publisher.isEmpty {
            items.append(SummaryItem(id: "publisher", label: "Yayınevi", value: publisher))
        }
        if let date = book.publishedDate, !date.isEmpty {
            items.append(SummaryItem(id: "date", label: "Yayın", value: String(date.prefix(4))))
        }
        if let langs = book.languages, !langs.isEmpty {
            items.append(SummaryItem(id: "language", label: "Dil", value: LanguageDisplayName.formattedList(for: langs)))
        }
        if let genre = book.genre ?? book.categories?.first, !genre.isEmpty {
            let cleanGenre = genre.components(separatedBy: "/").first?.trimmingCharacters(in: .whitespaces) ?? genre
            if !cleanGenre.isEmpty {
                items.append(SummaryItem(id: "genre", label: "Tür", value: cleanGenre))
            }
        }
        if let series = book.series?.trimmingCharacters(in: .whitespacesAndNewlines), !series.isEmpty {
            let seriesVal = SeriesOrder.formatDisplay(series: series, seriesNumber: book.seriesNumber)
            items.append(SummaryItem(id: "series", label: "Seri", value: seriesVal))
        }
        return items
    }
}
