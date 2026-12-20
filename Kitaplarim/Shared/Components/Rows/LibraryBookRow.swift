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
                        let remainingPages: Int? = {
                            guard let total = book.pageCount, total > 0 else { return nil }
                            return max(0, total - (book.currentPage ?? 0))
                        }()
                        let isFinishStep = remainingPages == 0
                        let stepAmount = remainingPages.map { min(10, $0) } ?? 10

                        Button {
                            onQuickIncrement()
                        } label: {
                            HStack(spacing: 3) {
                                Image(systemName: isFinishStep ? "checkmark" : "plus")
                                    .font(.system(size: 9, weight: .bold))
                                Text(isFinishStep ? "Bitir" : "\(stepAmount.formatted(.number)) sayfa")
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
                        .accessibilityLabel(
                            isFinishStep
                                ? "\(book.title) kitabını bitir"
                                : "\(book.title) için \(stepAmount) sayfa ilerlet"
                        )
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
            // Cover (clean, no status ribbon)
            BookCoverView(book: book, width: 54, height: 78)

            // Title, author, and single calm status/progress line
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

                if book.status == .reading, let pageCount = book.pageCount, let currentPage = book.currentPage, pageCount > 0 {
                    BookmarkProgressBar(
                        progress: Double(currentPage) / Double(pageCount),
                        height: 2,
                        ribbonSize: CGSize(width: 5, height: 8)
                    )
                    .padding(.top, 2)
                } else if book.status == .read, let rating = book.rating, rating > 0 {
                    EmptyView()
                } else {
                    statusSegment
                }
            }
            Spacer(minLength: 0)
        }
        .contentShape(Rectangle())
    }

    private var statusSegment: some View {
        HStack(spacing: 4) {
            Image(systemName: book.status.icon)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(book.status.color)
            Text(book.status.localizedTitle)
                .font(AppTypography.caption)
                .foregroundStyle(AppColors.textSecondary)
        }
        .lineLimit(1)
    }
}
