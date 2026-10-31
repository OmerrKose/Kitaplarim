//
//  LibraryBookCard.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 09.03.2026.
//

import SwiftUI

/// A rich 2-column vertical poster media card for the library grid view.
struct LibraryBookCard: View {
    let book: Book

    private let coverHeight: CGFloat = 200

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // ─── Vertical Cover with clean status badge ─────────
            ZStack(alignment: .topTrailing) {
                BookCoverView(
                    book: book,
                    width: nil,
                    height: coverHeight,
                    cornerRadius: AppRadius.medium,
                    shadowRadius: 0
                )
                .frame(maxWidth: .infinity)
                .frame(height: coverHeight)

                ReadingStatusBadge(status: book.status, isCompact: true, style: .onCover)
                    .padding(8)
            }
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous))

            // ─── Title, Author & Metadata ───────────────────────────────────
            VStack(alignment: .leading, spacing: 4) {
                Text(book.title)
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .lineLimit(2)
                    .foregroundStyle(AppColors.textPrimary)
                    .multilineTextAlignment(.leading)
                    .frame(height: 38, alignment: .topLeading)

                Text(book.authors.first ?? " ")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textSecondary)
                    .lineLimit(1)
                    .frame(height: 16, alignment: .leading)

                // Standardized footer slot (consistent 16pt height)
                HStack(spacing: 4) {
                    if book.status == .reading, let total = book.pageCount, let curr = book.currentPage, total > 0 {
                        BookProgressView(currentPage: curr, totalPages: total, isCompact: true, showPageCount: false)
                    } else if let rating = book.rating, rating > 0 {
                        StarRatingDisplayView(rating: rating)
                    } else if let pages = book.pageCount, pages > 0 {
                        Text("\(pages) sf")
                            .font(AppTypography.captionSmall)
                            .foregroundStyle(AppColors.textTertiary)
                    } else if let genre = book.genre ?? book.categories?.first, !genre.isEmpty {
                        Text(genre)
                            .font(AppTypography.captionSmall)
                            .foregroundStyle(AppColors.textTertiary)
                            .lineLimit(1)
                    } else {
                        Spacer()
                    }
                }
                .frame(height: 16, alignment: .leading)
            }
            .padding(.horizontal, 4)
            .padding(.bottom, 4)
        }
        .padding(8)
        .background(AppColors.card)
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.large, style: .continuous))
        .appShadow(AppShadow.subtle)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(book.title), \(book.authors.first ?? ""), \(book.status.localizedTitle)")
    }
}
