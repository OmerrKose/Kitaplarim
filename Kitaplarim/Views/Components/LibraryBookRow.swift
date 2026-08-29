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
            // Cover with reading progress line
            ZStack(alignment: .bottom) {
                BookCoverView(book: book, width: 52, height: 74, cornerRadius: AppRadius.sm)
                
                // Reading progress indicator
                if book.status == .reading, let pageCount = book.pageCount, let currentPage = book.currentPage, pageCount > 0 {
                    GeometryReader { geo in
                        let ratio = min(max(CGFloat(currentPage) / CGFloat(pageCount), 0), 1)
                        RoundedRectangle(cornerRadius: 1)
                            .fill(AppColors.primary)
                            .frame(width: geo.size.width * ratio, height: 2)
                    }
                    .frame(height: 2)
                    .frame(width: 52)
                    .padding(.bottom, -6)
                }
            }

            // Info
            VStack(alignment: .leading, spacing: 5) {
                Text(book.title)
                    .font(.system(.body, design: .default, weight: .semibold))
                    .lineLimit(2)

                if let author = book.authors.first {
                    Text(author)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer().frame(height: 2)

                ReadingStatusBadge(status: book.status)
            }

            Spacer()

            // Rating stars
            if let rating = book.rating, rating > 0 {
                HStack(spacing: 2) {
                    ForEach(0..<5) { i in
                        Image(systemName: i < rating ? "star.fill" : "star")
                            .font(.system(size: 9))
                            .foregroundColor(Color.yellow)
                    }
                }
                .padding(.trailing, 2)
            }
        }
        .padding(.vertical, 6)
    }
}
