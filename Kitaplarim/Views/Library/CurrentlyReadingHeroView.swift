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
    let onStartSession: (Book) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Şu An Okunanlar", systemImage: "book.pages.fill")
                    .font(.headline)
                    .foregroundStyle(.indigo)
                Spacer()
                Text("\(readingBooks.count) Kitap")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 20)

            if readingBooks.count == 1, let singleBook = readingBooks.first {
                NavigationLink(destination: BookDetailView(book: singleBook)) {
                    CurrentlyReadingCardView(book: singleBook, isCarousel: false, onStartSession: {
                        onStartSession(singleBook)
                    })
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 16)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(readingBooks) { book in
                            NavigationLink(destination: BookDetailView(book: book)) {
                                CurrentlyReadingCardView(book: book, isCarousel: true, onStartSession: {
                                    onStartSession(book)
                                })
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 16)
                }
            }
        }
    }
}

struct CurrentlyReadingCardView: View {
    @Bindable var book: Book
    let isCarousel: Bool
    let onStartSession: () -> Void
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        let total = book.pageCount ?? 0
        let current = book.currentPage ?? 0

        HStack(spacing: 14) {
            BookCoverView(book: book, width: 68, height: 100, cornerRadius: AppRadius.small, shadowRadius: 4)

            VStack(alignment: .leading, spacing: 6) {
                Text(book.title)
                    .font(AppTypography.subheadlineBold)
                    .foregroundStyle(AppColors.textPrimary)
                    .lineLimit(2)

                if let author = book.authors.first {
                    Text(author)
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textSecondary)
                        .lineLimit(1)
                }

                // Standardized Progress View
                BookProgressView(currentPage: current, totalPages: total, isCompact: false, showPageCount: true)

                // Action buttons
                HStack(spacing: 8) {
                    Button {
                        onStartSession()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "timer")
                            Text("Okumaya Başla")
                        }
                        .font(AppTypography.statusBadgeLarge)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(AppColors.primary)
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)

                    Button {
                        withAnimation {
                            book.incrementProgress(by: 10)
                            try? modelContext.save()
                        }
                        HapticManager.impact(.light)
                    } label: {
                        Text("+10 sf")
                            .font(AppTypography.statusBadgeLarge)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(AppColors.primaryLight)
                            .foregroundStyle(AppColors.primary)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(14)
        .frame(width: isCarousel ? 320 : nil)
        .frame(maxWidth: isCarousel ? nil : .infinity)
        .background(AppColors.card)
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.large, style: .continuous))
        .appShadow(AppShadow.subtle)
    }
}
