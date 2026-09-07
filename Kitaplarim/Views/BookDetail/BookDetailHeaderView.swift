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
            // Native, crisp book cover with subtle depth
            BookCoverView(
                book: book,
                width: 140,
                height: 210,
                cornerRadius: AppRadius.medium,
                shadowRadius: 10,
                shadowY: 5
            )
            .padding(.top, AppSpacing.sm)

            // Title & Author & Rating
            VStack(spacing: AppSpacing.xs) {
                Text(book.title)
                    .font(.title2.weight(.bold))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(AppColors.primaryText)
                    .padding(.horizontal, AppSpacing.screenHorizontal)

                if !book.authors.isEmpty {
                    Text(book.authors.joined(separator: ", "))
                        .font(.subheadline)
                        .foregroundStyle(AppColors.secondaryText)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, AppSpacing.screenHorizontal)
                }

                StarRatingView(rating: Binding(
                    get: { book.rating ?? 0 },
                    set: { book.rating = $0 == book.rating ? nil : $0 }
                ))
                .padding(.top, AppSpacing.xxs)

                // Clean Apple Books style natural metadata line (e.g. "2024 · 384 sayfa · Roman")
                if let meta = naturalMetadataText {
                    Text(meta)
                        .font(AppTypography.footnote)
                        .foregroundStyle(AppColors.textSecondary)
                        .padding(.top, 2)
                }
            }
        }
    }

    private var naturalMetadataText: String? {
        var items: [String] = []
        if let date = book.publishedDate, !date.isEmpty {
            items.append(String(date.prefix(4)))
        }
        if let pages = book.pageCount, pages > 0 {
            items.append("\(pages) sayfa")
        }
        if let genre = book.genre ?? book.categories?.first, !genre.isEmpty {
            let cleanGenre = genre.components(separatedBy: "/").first?.trimmingCharacters(in: .whitespaces) ?? genre
            if !cleanGenre.isEmpty {
                items.append(cleanGenre)
            }
        }
        return items.isEmpty ? nil : items.joined(separator: " · ")
    }
}
