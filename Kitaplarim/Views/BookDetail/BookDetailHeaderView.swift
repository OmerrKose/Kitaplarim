//
//  BookDetailHeaderView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.09.2026.
//

import SwiftUI

struct BookDetailHeaderView: View {
    @Bindable var book: Book

    var body: some View {
        VStack(spacing: AppSpacing.md) {
            // Hero Cover with subtle ambient pedestal glow
            ZStack {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(AppColors.primary.opacity(0.08))
                    .frame(width: 158, height: 228)
                    .blur(radius: 18)
                    .offset(y: 8)

                BookCoverView(
                    book: book,
                    width: 146,
                    height: 218,
                    cornerRadius: AppRadius.medium,
                    shadowRadius: 12,
                    shadowY: 6
                )
            }
            .padding(.top, AppSpacing.xs)

            // Title, Author & Tactile Rating Pill
            VStack(spacing: 8) {
                Text(book.title)
                    .font(.system(.title2, design: .rounded).weight(.bold))
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .foregroundStyle(AppColors.primaryText)
                    .padding(.horizontal, AppSpacing.screenHorizontal)

                if !book.authors.isEmpty {
                    Text(book.authors.joined(separator: ", "))
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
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
                    HStack(spacing: 4) {
                        Image(systemName: item.icon)
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(AppColors.primary)
                        Text(item.label.uppercased())
                            .font(.system(size: 10, weight: .bold))
                            .tracking(0.4)
                            .foregroundStyle(AppColors.textTertiary)
                            .lineLimit(1)
                    }

                    Text(item.value)
                        .font(.system(size: 13.5, weight: .bold, design: .rounded))
                        .foregroundStyle(AppColors.textPrimary)
                        .lineLimit(1)
                        .truncationMode(.tail)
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
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.large, style: .continuous))
        .appSubtleBorder(radius: AppRadius.large)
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
        if let series = book.series, !series.isEmpty {
            let seriesVal = [series, book.seriesNumber].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " #")
            items.append(("books.vertical.fill", "Seri", seriesVal))
        }
        if let translator = book.translators?.first, !translator.isEmpty {
            items.append(("person.2.fill", "Çeviri", translator))
        }
        return items
    }
}
