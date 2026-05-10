//
//  ListRow.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 16.02.2026.
//

import SwiftUI

/// Modern list row for a library list.
struct ListRow: View {
    let list: LibraryList
    var highlightText: String = ""

    private var bookCovers: [Book] {
        let books = list.books ?? []
        return Array(books.filter { $0.thumbnailURL != nil || $0.coverImageData != nil }.prefix(3))
    }

    private var matchingBooks: [Book] {
        guard !highlightText.isEmpty else { return [] }
        let query = highlightText.lowercased()
        return (list.books ?? []).filter { book in
            book.title.lowercased().contains(query) ||
            book.authors.contains { $0.lowercased().contains(query) }
        }
    }

    var body: some View {
        HStack(spacing: 14) {
            // Cover thumbnail
            coverThumbnail
                .frame(width: 52, height: 52)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .shadow(color: .black.opacity(0.15), radius: 3, x: 0, y: 2)

            VStack(alignment: .leading, spacing: 4) {
                Text(list.name)
                    .font(.system(.body, design: .default, weight: .semibold))
                    .lineLimit(1)

                let count = list.books?.count ?? 0
                Text("\(count) kitap")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                if !matchingBooks.isEmpty {
                    Text(matchingBooks.map { $0.title }.prefix(2).joined(separator: ", "))
                        .font(.caption)
                        .foregroundStyle(.blue)
                        .lineLimit(1)
                }
            }

            Spacer()
        }
        .padding(.vertical, 6)
    }

    @ViewBuilder
    private var coverThumbnail: some View {
        if let data = list.coverImageData, let img = UIImage(data: data) {
            Image(uiImage: img).resizable().aspectRatio(contentMode: .fill)
        } else if !bookCovers.isEmpty {
            // Stacked covers
            ZStack {
                ForEach(Array(bookCovers.enumerated()), id: \.element.id) { index, book in
                    bookCoverView(for: book)
                        .frame(width: 36, height: 52)
                        .clipShape(RoundedRectangle(cornerRadius: 5))
                        .shadow(radius: 1)
                        .offset(x: CGFloat(index) * 7, y: CGFloat(index) * -1)
                }
            }
            .frame(width: 52, height: 52, alignment: .leading)
        } else {
            // Icon fallback
            ZStack {
                LinearGradient(
                    colors: [.indigo.opacity(0.75), .purple.opacity(0.55)],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                )
                Image(systemName: list.symbolName)
                    .font(.title3.weight(.medium))
                    .foregroundStyle(.white)
            }
        }
    }

    @ViewBuilder
    private func bookCoverView(for book: Book) -> some View {
        if let data = book.coverImageData, let img = UIImage(data: data) {
            Image(uiImage: img).resizable().aspectRatio(contentMode: .fill)
        } else if let url = book.thumbnailURL {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let img): img.resizable().aspectRatio(contentMode: .fill)
                default: Rectangle().foregroundStyle(.gray.opacity(0.3))
                }
            }
        } else {
            Rectangle().foregroundStyle(.gray.opacity(0.3))
        }
    }
}
