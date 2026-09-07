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

                ReadingStatusBadge(status: book.status, isCompact: true)
                    .padding(8)
            }
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous))

            // ─── Title, Author & Metadata ───────────────────────────────────
            VStack(alignment: .leading, spacing: 4) {
                Text(book.title)
                    .font(AppTypography.subheadlineBold)
                    .lineLimit(2)
                    .foregroundStyle(AppColors.textPrimary)
                    .multilineTextAlignment(.leading)

                if let author = book.authors.first {
                    Text(author)
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textSecondary)
                        .lineLimit(1)
                }

                // In-card progress or rating
                if book.status == .reading, let total = book.pageCount, let curr = book.currentPage, total > 0 {
                    BookProgressView(currentPage: curr, totalPages: total, isCompact: true, showPageCount: false)
                        .padding(.top, 2)
                } else if let rating = book.rating, rating > 0 {
                    StarRatingDisplayView(rating: rating)
                        .padding(.top, 2)
                }
            }
            .padding(.horizontal, 4)
            .padding(.bottom, 4)
        }
        .padding(8)
        .background(AppColors.card)
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.large, style: .continuous))
        .appShadow(AppShadow.subtle)
    }
}
