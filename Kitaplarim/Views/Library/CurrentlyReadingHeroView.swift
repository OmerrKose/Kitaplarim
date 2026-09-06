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
        let ratio = total > 0 ? min(1.0, Double(current) / Double(total)) : 0.0
        let percent = Int(ratio * 100)
        let progressColor = Color.readingProgressColor(for: ratio)

        HStack(spacing: 14) {
            BookCoverView(book: book, width: 68, height: 100, cornerRadius: 8, shadowRadius: 6)

            VStack(alignment: .leading, spacing: 6) {
                Text(book.title)
                    .font(.subheadline.bold())
                    .foregroundStyle(.primary)
                    .lineLimit(2)

                if let author = book.authors.first {
                    Text(author)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                // Progress bar and page counts
                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        ProgressView(value: ratio).tint(progressColor)
                        Text("%\(percent)")
                            .font(.caption2.bold())
                            .foregroundStyle(progressColor)
                    }
                    Text("\(current) / \(total > 0 ? "\(total)" : "?") sayfa")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }

                // Action buttons
                HStack(spacing: 8) {
                    Button {
                        onStartSession()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "timer")
                            Text("Okumaya Başla")
                        }
                        .font(.system(size: 11, weight: .bold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.indigo)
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
                            .font(.system(size: 11, weight: .bold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color.indigo.opacity(0.12))
                            .foregroundStyle(.indigo)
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
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.04), radius: 6, x: 0, y: 2)
    }
}
