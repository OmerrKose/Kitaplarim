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

    var body: some View {
        HStack(spacing: 14) {
            // Cover
            BookCoverView(book: book, width: 54, height: 78, cornerRadius: AppRadius.sm)

            // Info & In-Row Progress
            VStack(alignment: .leading, spacing: 4) {
                Text(book.title)
                    .font(.system(.body, design: .default, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(2)

                if let author = book.authors.first {
                    Text(author)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                if book.status == .reading, let pageCount = book.pageCount, let currentPage = book.currentPage, pageCount > 0 {
                    let ratio = min(max(Double(currentPage) / Double(pageCount), 0), 1.0)
                    let percent = Int(ratio * 100)
                    let progressColor = Color.readingProgressColor(for: ratio)

                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            ProgressView(value: ratio)
                                .tint(progressColor)
                                .scaleEffect(x: 1, y: 1.2, anchor: .center)

                            Text("%\(percent)")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundStyle(progressColor)
                        }

                        Text("\(currentPage) / \(pageCount) sayfa")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 2)
                } else {
                    ReadingStatusBadge(status: book.status)
                        .padding(.top, 2)
                }
            }

            Spacer(minLength: 0)

            // Rating stars
            if let rating = book.rating, rating > 0 {
                HStack(spacing: 2) {
                    ForEach(1...5, id: \.self) { star in
                        Image(systemName: star <= rating ? "star.fill" : "star")
                            .font(.system(size: 10))
                            .foregroundStyle(star <= rating ? Color.orange : Color(.systemGray4))
                    }
                }
            }
        }
        .padding(.vertical, 6)
    }
}
