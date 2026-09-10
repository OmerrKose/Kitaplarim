//
//  LibraryBookRow.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import SwiftUI

/// Modern list row for a book in the library.
struct LibraryBookRow: View {
    let book: Book
    var searchText: String = ""
    var onQuickIncrement: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 14) {
            // Cover
            BookCoverView(book: book, width: 54, height: 78, cornerRadius: AppRadius.sm)

            // Info & In-Row Progress
            VStack(alignment: .leading, spacing: 4) {
                Text(book.title)
                    .font(AppTypography.bodyMedium)
                    .foregroundStyle(AppColors.textPrimary)
                    .lineLimit(2)

                if let author = book.authors.first {
                    Text(author)
                        .font(AppTypography.subheadline)
                        .foregroundStyle(AppColors.textSecondary)
                        .lineLimit(1)
                }

                // Metadata Chips: Genre, Page Count & Publisher
                HStack(spacing: 6) {
                    if let genre = book.genre ?? book.categories?.first, !genre.isEmpty {
                        Text(genre)
                            .font(AppTypography.captionSmall)
                            .lineLimit(1)
                            .truncationMode(.tail)
                            .foregroundStyle(AppColors.textSecondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(AppColors.secondarySurface)
                            .clipShape(Capsule())
                    }

                    if let pages = book.pageCount, pages > 0 {
                        Text("\(pages) sf")
                            .font(AppTypography.captionSmall)
                            .foregroundStyle(AppColors.textSecondary)
                    }

                    if let publisher = book.publisher, !publisher.isEmpty {
                        Text("• \(publisher)")
                            .font(AppTypography.captionSmall)
                            .foregroundStyle(AppColors.textTertiary)
                            .lineLimit(1)
                    }
                }

                if book.status == .reading, let pageCount = book.pageCount, let currentPage = book.currentPage, pageCount > 0 {
                    BookProgressView(currentPage: currentPage, totalPages: pageCount, isCompact: true)
                        .padding(.top, 2)
                } else {
                    ReadingStatusBadge(status: book.status, isCompact: true)
                        .padding(.top, 2)
                }
            }

            Spacer(minLength: 0)

            // Trailing: quick increment for currently reading, or star rating
            if book.status == .reading, let onQuickIncrement {
                Button {
                    onQuickIncrement()
                } label: {
                    HStack(spacing: 2) {
                        Image(systemName: "plus")
                            .font(.system(size: 8, weight: .bold))
                        Text("10 sf")
                            .font(AppTypography.captionSmall)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(AppColors.secondarySurface)
                    .foregroundStyle(AppColors.textSecondary)
                    .clipShape(Capsule())
                    .appSubtleBorder(radius: AppRadius.badge)
                }
                .buttonStyle(.plain)
            } else if let rating = book.rating, rating > 0 {
                StarRatingDisplayView(rating: rating)
            }
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(book.title), \(book.authors.first ?? ""), \(book.status.localizedTitle)")
    }
}
