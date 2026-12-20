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
            // ─── Vertical Cover with spine and bookmark status ribbon ───
            BookCoverView(
                book: book,
                width: nil,
                height: coverHeight,
                cornerRadius: AppRadius.cover,
                shadowRadius: 0,
                statusRibbon: book.status
            )
            .frame(maxWidth: .infinity)
            .frame(height: coverHeight)
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.cover, style: .continuous))
            // ─── Title, Author & Metadata ───────────────────────────────────
            VStack(alignment: .leading, spacing: 4) {
                Text(book.title)
                    .font(AppTypography.bookTitle)
                    .lineLimit(2)
                    .foregroundStyle(AppColors.textPrimary)
                    .multilineTextAlignment(.leading)
                    .frame(height: 38, alignment: .topLeading)

                Text(book.authors.first ?? " ")
                    .font(AppTypography.bookAuthor)
                    .foregroundStyle(AppColors.textSecondary)
                    .lineLimit(1)
                    .frame(height: 16, alignment: .leading)
                // Standardized footer slot (consistent 16pt height)
                HStack(spacing: 4) {
                    if book.status == .reading, let total = book.pageCount, let curr = book.currentPage, total > 0 {
                        BookmarkProgressBar(
                            progress: Double(curr) / Double(total),
                            height: 2,
                            ribbonSize: CGSize(width: 5, height: 7)
                        )
                    } else if let rating = book.rating, rating > 0 {
                        StarRatingDisplayView(rating: rating)
                    } else if let pages = book.pageCount, pages > 0 {
                        Text("\(pages.formatted(.number)) sayfa")
                            .font(AppTypography.captionSmall)
                            .monospacedDigit()
                            .foregroundStyle(AppColors.textTertiary)
                            .lineLimit(2)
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
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
        .appShadow(AppShadow.subtle)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(book.title), \(book.authors.first ?? ""), \(book.status.localizedTitle)")
    }
}
