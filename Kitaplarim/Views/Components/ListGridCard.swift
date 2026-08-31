//
//  ListGridCard.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 09.03.2026.
//

import SwiftUI

/// A modern Netflix-style grid card for a library list.
struct ListGridCard: View {
    let list: LibraryList

    private let coverHeight: CGFloat = 120
    private let textHeight: CGFloat = 42

    private var bookCovers: [Book] {
        let books = list.books ?? []
        return Array(books.filter { $0.thumbnailURL != nil || $0.coverImageData != nil }.prefix(4))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // ─── Cover ───────────────────────────────────────────
            coverArea
                .frame(maxWidth: .infinity)
                .frame(height: coverHeight)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .shadow(color: .black.opacity(0.18), radius: 4, x: 0, y: 2)

            // ─── Title & count ────────────────────────────────────
            VStack(alignment: .leading, spacing: 2) {
                Text(list.name)
                    .font(.caption.bold())
                    .lineLimit(2)
                    .foregroundStyle(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                let count = list.books?.count ?? 0
                Text("\(count) kitap")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 6)
            .padding(.horizontal, 2)
            .frame(height: textHeight, alignment: .top)
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private var coverArea: some View {
        if let data = list.coverImageData, let img = UIImage(data: data) {
            Image(uiImage: img).resizable().aspectRatio(contentMode: .fill)
        } else if bookCovers.count >= 4 {
            // 2×2 mosaic
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 2), GridItem(.flexible(), spacing: 2)], spacing: 2) {
                ForEach(bookCovers) { book in
                    bookThumb(book).frame(height: coverHeight / 2).clipped()
                }
            }
        } else if bookCovers.count >= 2 {
            HStack(spacing: 2) {
                ForEach(bookCovers) { book in
                    bookThumb(book).frame(maxWidth: .infinity).clipped()
                }
            }
        } else if let first = bookCovers.first {
            bookThumb(first).frame(maxWidth: .infinity)
        } else {
            ZStack {
                LinearGradient(colors: [.indigo.opacity(0.7), .purple.opacity(0.5)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                Image(systemName: list.symbolName)
                    .font(.system(size: 36, weight: .medium))
                    .foregroundStyle(.white.opacity(0.9))
            }
        }
    }

    @ViewBuilder
    private func bookThumb(_ book: Book) -> some View {
        if let data = book.coverImageData, let img = UIImage(data: data) {
            Image(uiImage: img).resizable().aspectRatio(contentMode: .fill)
        } else if let url = book.thumbnailURL {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let img): img.resizable().aspectRatio(contentMode: .fill)
                default: Rectangle().foregroundStyle(.gray.opacity(0.2))
                }
            }
        } else {
            Rectangle().foregroundStyle(.gray.opacity(0.2))
        }
    }
}
