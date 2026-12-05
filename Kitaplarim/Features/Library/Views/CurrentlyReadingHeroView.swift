//
//  CurrentlyReadingHeroView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.08.2026.
//

import SwiftUI
import SwiftData

struct CurrentlyReadingHeroView: View {
    let readingBooks: [Book]
    let onSelectBook: (Book) -> Void
    let onStartSession: (Book) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Şu An Okunanlar", count: readingBooks.count)
                .padding(.horizontal, 20)

            if readingBooks.count == 1, let singleBook = readingBooks.first {
                CurrentlyReadingCardView(
                    book: singleBook,
                    onSelect: { onSelectBook(singleBook) },
                    onStartSession: { onStartSession(singleBook) }
                )
                .padding(.horizontal, 16)
            } else {
                // Cards take 86% of the visible width (so the next one peeks) and snap card by card.
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 14) {
                        ForEach(readingBooks) { book in
                            CurrentlyReadingCardView(
                                book: book,
                                onSelect: { onSelectBook(book) },
                                onStartSession: { onStartSession(book) }
                            )
                            .containerRelativeFrame(.horizontal) { width, _ in min(width * 0.86, 380) }
                        }
                    }
                    .scrollTargetLayout()
                }
                .scrollTargetBehavior(.viewAligned)
                .safeAreaPadding(.horizontal, 16)
            }
        }
    }
}

struct CurrentlyReadingCardView: View {
    @Bindable var book: Book
    let onSelect: () -> Void
    let onStartSession: () -> Void

    var body: some View {
        let total = book.pageCount ?? 0
        let current = book.currentPage ?? 0
        let isNotStarted = current == 0 || total == 0
        let ratio = total > 0 ? min(max(Double(current) / Double(total), 0.0), 1.0) : 0.0
        let percent = Int(ratio * 100)

        VStack(spacing: 0) {
            // Tappable upper area for opening book detail
            Button {
                onSelect()
            } label: {
                HStack(spacing: 14) {
                    BookCoverView(book: book, width: 64, height: 96)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(book.title)
                            .font(AppTypography.bookTitle)
                            .foregroundStyle(AppColors.textPrimary)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)

                        if let author = book.authors.first {
                            Text(author)
                                .font(AppTypography.bookAuthor)
                                .foregroundStyle(AppColors.textSecondary)
                                .lineLimit(1)
                        }

                        Spacer(minLength: 6)

                        VStack(alignment: .leading, spacing: 5) {
                            BookmarkProgressBar(progress: ratio)
                            Text(total > 0 ? "\(current) / \(total) sayfa · %\(percent)" : "%\(percent)")
                                .font(AppTypography.captionSmall)
                                .monospacedDigit()
                                .foregroundStyle(AppColors.textSecondary)
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("Okuma ilerlemesi")
                        .accessibilityValue("%\(percent), \(current) / \(total) sayfa")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 14)
                .padding(.top, 14)
                .padding(.bottom, 12)
                .contentShape(Rectangle())
            }
            .buttonStyle(CardPressButtonStyle())

            Divider()
                .opacity(0.6)
                .padding(.horizontal, 14)

            // Single Primary Reading Action
            Button {
                onStartSession()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: isNotStarted ? "play.fill" : "timer")
                        .font(AppTypography.captionBold)
                    Text(isNotStarted ? "Okumaya Başla" : "Okumaya Devam Et")
                        .font(AppTypography.subheadlineBold)
                }
                .frame(maxWidth: .infinity)
                .frame(minHeight: 44)
                .background(AppColors.primaryFill)
                .foregroundStyle(AppColors.onPrimaryFill)
                .clipShape(Capsule())
            }
            .buttonStyle(CardPressButtonStyle())
            .padding(.horizontal, 14)
            .padding(.top, 10)
            .padding(.bottom, 14)
        }
        .frame(maxWidth: .infinity)
        .appCardSurface()
    }
}
