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
    var onSelect: (() -> Void)? = nil
    var onQuickIncrement: (() -> Void)? = nil
    var onStartSession: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 14) {
            rowContentButton
            // Trailing: actions for reading book or rating
            if book.status == .reading {
                HStack(spacing: 6) {
                    if let onStartSession {
                        Button {
                            onStartSession()
                        } label: {
                            Image(systemName: "play.fill")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(AppColors.primary)
                                .frame(width: 32, height: 32)
                                .background(AppColors.primary.opacity(0.12))
                                .clipShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Okumayı başlat")
                    }

                    if let onQuickIncrement {
                        Button {
                            onQuickIncrement()
                        } label: {
                            HStack(spacing: 3) {
                                Image(systemName: "plus")
                                    .font(.system(size: 9, weight: .bold))
                                Text("10 sf")
                                    .font(AppTypography.captionBold)
                                    .monospacedDigit()
                            }
                            .padding(.horizontal, 11)
                            .padding(.vertical, 7)
                            .background(AppColors.secondarySurface)
                            .foregroundStyle(AppColors.primary)
                            .clipShape(Capsule())
                            .appCapsuleBorder()
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(book.title) için 10 sayfa ilerlet")
                    }
                }
            } else if let rating = book.rating, rating > 0 {
                StarRatingDisplayView(rating: rating)
            }
        }
    }

    @ViewBuilder
    private var rowContentButton: some View {
        let baseButton = Button {
            onSelect?()
        } label: {
            HStack(spacing: 14) {
                // Cover
                BookCoverView(book: book, width: 54, height: 78, cornerRadius: AppRadius.sm)

                // Info & In-Row Progress
                VStack(alignment: .leading, spacing: 5) {
                    Text(book.title)
                        .font(.system(.headline, design: .rounded).weight(.bold))
                        .foregroundStyle(AppColors.textPrimary)
                        .lineLimit(2)
                        .lineSpacing(1.5)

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
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(AppColors.secondarySurface)
                                .clipShape(Capsule())
                        }

                        if let pages = book.pageCount, pages > 0 {
                            Text("\(pages) sf")
                                .font(AppTypography.captionSmall)
                                .monospacedDigit()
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
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(book.title), \(book.authors.first ?? ""), \(book.status.localizedTitle)")

        if book.status == .reading, let onStartSession {
            baseButton.accessibilityAction(named: "Okumayı başlat") {
                onStartSession()
            }
        } else {
            baseButton
        }
    }
}
