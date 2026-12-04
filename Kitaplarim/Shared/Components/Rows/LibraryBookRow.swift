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
            rowMain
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

    /// Wraps the row in a Button only when `onSelect` is set; otherwise a Button with no
    /// action would swallow taps meant for the caller's NavigationLink or tap gesture.
    @ViewBuilder
    private var rowMain: some View {
        let accessibilityText = "\(book.title), \(book.authors.first ?? ""), \(book.status.localizedTitle)"
        if let onSelect {
            let button = Button(action: onSelect) { rowContent }
                .buttonStyle(.plain)
                .accessibilityElement(children: .combine)
                .accessibilityLabel(accessibilityText)
            if book.status == .reading, let onStartSession {
                button.accessibilityAction(named: "Okumayı başlat") {
                    onStartSession()
                }
            } else {
                button
            }
        } else {
            rowContent
                .accessibilityElement(children: .combine)
                .accessibilityLabel(accessibilityText)
        }
    }

    private var rowContent: some View {
        HStack(spacing: 14) {
            // Cover
            BookCoverView(book: book, width: 54, height: 78, cornerRadius: 2, statusRibbon: book.status)

            // Info & In-Row Progress
            VStack(alignment: .leading, spacing: 4) {
                Text(book.title)
                    .font(AppTypography.bookTitle)
                    .foregroundStyle(AppColors.textPrimary)
                    .lineLimit(2)
                    .lineSpacing(1.5)

                if let author = book.authors.first {
                    Text(author)
                        .font(AppTypography.bookAuthor)
                        .foregroundStyle(AppColors.textSecondary)
                        .lineLimit(1)
                }

                infoLine

                if book.status == .reading, let pageCount = book.pageCount, let currentPage = book.currentPage, pageCount > 0 {
                    BookmarkProgressBar(
                        progress: Double(currentPage) / Double(pageCount),
                        height: 2,
                        ribbonSize: CGSize(width: 5, height: 8)
                    )
                    .padding(.top, 2)
                }
            }
            Spacer(minLength: 0)
        }
        .contentShape(Rectangle())
    }

    // MARK: - Info Line (Genre · Pages · Status)
    private var infoLine: some View {
        let rawGenre = book.genre ?? book.categories?.first
        let genre = rawGenre?.trimmingCharacters(in: .whitespacesAndNewlines)
        let hasGenre = genre != nil && !genre!.isEmpty
        let hasPages = (book.pageCount ?? 0) > 0

        return ViewThatFits(in: .horizontal) {
            // Tier 1: All metadata fits (Genre · Pages · Status)
            HStack(spacing: 5) {
                if hasGenre, let genre {
                    Text(genre)
                        .lineLimit(1)
                    Text("·")
                }
                if hasPages, let pages = book.pageCount {
                    Text("\(pages) sf")
                        .monospacedDigit()
                        .lineLimit(1)
                    Text("·")
                }
                statusSegment
            }
            .font(AppTypography.caption)
            .foregroundStyle(AppColors.textSecondary)

            // Tier 2: Space tight - drop pages first (Genre · Status)
            HStack(spacing: 5) {
                if hasGenre, let genre {
                    Text(genre)
                        .lineLimit(1)
                    Text("·")
                }
                statusSegment
            }
            .font(AppTypography.caption)
            .foregroundStyle(AppColors.textSecondary)

            // Tier 3: Critical space - drop genre next (Status only)
            HStack(spacing: 5) {
                statusSegment
            }
            .font(AppTypography.caption)
            .foregroundStyle(AppColors.textSecondary)
        }
    }

    private var statusSegment: some View {
        HStack(spacing: 3) {
            Image(systemName: book.status.icon)
                .font(.system(size: 9, weight: .semibold))
            Text(book.status.localizedTitle)
                .font(AppTypography.caption.weight(.semibold))
        }
        .foregroundStyle(book.status.color)
        .lineLimit(1)
        .fixedSize()
    }
}
