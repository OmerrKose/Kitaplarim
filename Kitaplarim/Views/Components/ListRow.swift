//
//  ListRow.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 16.02.2026.
//

import SwiftUI

/// Row view for displaying a library list with cover image, name, and book count.
/// Supports search highlighting by showing matching book titles.
struct ListRow: View {
    /// The library list to display
    let list: LibraryList
    
    /// Optional search text to highlight matching books
    var highlightText: String = ""
    
    /// Up to 3 books with cover images (for fallback display when list has no custom cover)
    private var bookCovers: [Book] {
        let books = list.books ?? []
        return Array(books.filter { $0.thumbnailURL != nil || $0.coverImageData != nil }.prefix(3))
    }
    
    /// Books that match the search query (for subtitle display)
    private var matchingBooks: [Book] {
        guard !highlightText.isEmpty else { return [] }
        let query = highlightText.lowercased()
        return (list.books ?? []).filter { book in
            book.title.lowercased().contains(query) ||
            book.authors.contains { $0.lowercased().contains(query) }
        }
    }
    
    var body: some View {
        HStack(spacing: 12) {
            if let coverData = list.coverImageData, let uiImage = UIImage(data: coverData) {
                Image(uiImage: uiImage)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 50, height: 50)
                    .cornerRadius(10)
                    .clipped()
            } else if !bookCovers.isEmpty {
                ZStack {
                    ForEach(Array(bookCovers.enumerated()), id: \.element.id) { index, book in
                        bookCoverView(for: book)
                            .frame(width: 32, height: 44)
                            .cornerRadius(4)
                            .shadow(radius: 1)
                            .offset(x: CGFloat(index) * 8)
                    }
                }
                .frame(width: 50, height: 50, alignment: .leading)
            } else {
                Image(systemName: list.symbolName)
                    .font(.title2)
                    .foregroundStyle(.indigo)
                    .frame(width: 50, height: 50)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(list.name)
                    .font(.headline)
                Text("\(list.books?.count ?? 0) books")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                
                // Show matching books when searching
                if !matchingBooks.isEmpty {
                    Text(matchingBooks.map { $0.title }.prefix(2).joined(separator: ", "))
                        .font(.caption2)
                        .foregroundStyle(.blue)
                        .lineLimit(1)
                }
            }
            
            Spacer()
        }
        .padding(.vertical, 4)
    }
    
    @ViewBuilder
    private func bookCoverView(for book: Book) -> some View {
        if let coverData = book.coverImageData, let uiImage = UIImage(data: coverData) {
            Image(uiImage: uiImage)
                .resizable()
                .aspectRatio(contentMode: .fill)
        } else if let url = book.thumbnailURL {
            AsyncImage(url: url) { image in
                image.resizable().aspectRatio(contentMode: .fill)
            } placeholder: {
                Rectangle().foregroundStyle(.gray.opacity(0.3))
            }
        }
    }
}
