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
            }

            // App Store / Apple Books style horizontal metadata strip
            metadataBar
        }
    }

    @ViewBuilder
    private var metadataBar: some View {
        let hasPublishedDate = book.publishedDate != nil
        let hasGenre = (book.genre ?? book.categories?.first) != nil
        let hasPages = book.pageCount != nil
        let hasPublisher = book.publisher != nil

        if hasPublishedDate || hasGenre || hasPages || hasPublisher {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: AppSpacing.lg) {
                    Spacer(minLength: AppSpacing.xs)
                    if let date = book.publishedDate {
                        MetaStatBox(title: "YAYIN", value: String(date.prefix(4)), maxWidth: 60)
                    }
                    if let genre = book.genre ?? book.categories?.first {
                        let cleanGenre = genre.components(separatedBy: "/").first?.trimmingCharacters(in: .whitespaces) ?? genre
                        MetaStatBox(title: "TÜR", value: cleanGenre, maxWidth: 95)
                    }
                    if let pages = book.pageCount {
                        MetaStatBox(title: "SAYFA", value: "\(pages)", maxWidth: 65)
                    }
                    if let publisher = book.publisher {
                        MetaStatBox(title: "YAYINEVİ", value: publisher, maxWidth: 115)
                    }
                    Spacer(minLength: AppSpacing.xs)
                }
            }
            .padding(.top, AppSpacing.xs)
        }
    }
}
