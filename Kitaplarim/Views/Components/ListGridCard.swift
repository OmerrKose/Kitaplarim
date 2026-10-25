//
//  ListGridCard.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 09.03.2026.
//

import SwiftUI

/// A vertical book-cover proportioned grid card for a library list.
struct ListGridCard: View {
    let list: LibraryList
    @ScaledMetric(relativeTo: .largeTitle) private var emptySymbolSize: CGFloat = 40
    private let coverHeight: CGFloat = 216
    private let textHeight: CGFloat = 46
    private var bookCovers: [Book] {
        let books = list.books ?? []
        return Array(books.filter { $0.thumbnailURL != nil || $0.coverImageData != nil }.prefix(4))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // ─── Vertical Book-Cover Area ─────────────────────────
            ZStack(alignment: .bottomLeading) {
                coverArea
                    .frame(maxWidth: .infinity)
                    .frame(height: coverHeight)
                    .clipped()

                // Subtle book-spine highlight along the left edge
                HStack(spacing: 0) {
                    LinearGradient(
                        colors: [.black.opacity(0.22), .white.opacity(0.18), .clear],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: 10)
                    Spacer()
                }
                .frame(height: coverHeight)
                .allowsHitTesting(false)

                // Book count pill badge in bottom-left corner of cover
                let count = list.books?.count ?? 0
                HStack(spacing: 4) {
                    Image(systemName: list.symbolName)
                        .font(.caption2.bold())
                    Text("\(count) kitap")
                        .font(.system(.caption2, design: .rounded).weight(.bold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(.black.opacity(0.62))
                .clipShape(Capsule())
                .padding(10)
            }
            .frame(maxWidth: .infinity)
            .frame(height: coverHeight)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(AppColors.border, lineWidth: 0.75)
            )
            .shadow(color: .black.opacity(0.16), radius: 5, x: 0, y: 3)

            // ─── List Title ───────────────────────────────────────
            VStack(alignment: .leading, spacing: 2) {
                Text(list.name)
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .lineLimit(2)
                    .foregroundStyle(AppColors.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 2)
            .frame(height: textHeight, alignment: .topLeading)
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private var coverArea: some View {
        let listColor = list.hexColor.flatMap { Color(hex: $0) } ?? AppColors.accent
        if let data = list.coverImageData, let img = UIImage(data: data) {
            Image(uiImage: img)
                .resizable()
                .aspectRatio(contentMode: .fill)
        } else if bookCovers.count >= 4 {
            // 2×2 vertical book cover mosaic (each cell is ~85×107 vertical ratio)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 2), GridItem(.flexible(), spacing: 2)], spacing: 2) {
                ForEach(bookCovers) { book in
                    bookThumb(book)
                        .frame(height: (coverHeight - 2) / 2)
                        .clipped()
                }
            }
        } else if let first = bookCovers.first {
            bookThumb(first)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            // Styled vertical book cover when empty
            ZStack {
                LinearGradient(
                    colors: [listColor.opacity(0.22), listColor.opacity(0.08)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .strokeBorder(listColor.opacity(0.28), lineWidth: 1)
                    .padding(14)
                VStack(spacing: 10) {
                    Image(systemName: list.symbolName)
                        .font(.system(size: emptySymbolSize, weight: .semibold))
                    Text(list.name)
                        .font(.system(.caption, design: .serif).weight(.semibold))
                        .foregroundStyle(listColor.opacity(0.85))
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .padding(.horizontal, 20)
                }
            }
        }
    }

    @ViewBuilder
    private func bookThumb(_ book: Book) -> some View {
        if let data = book.coverImageData, let img = UIImage(data: data) {
            Image(uiImage: img)
                .resizable()
                .aspectRatio(contentMode: .fill)
        } else if let url = book.thumbnailURL {
            CachedAsyncImage(url: url) { img in
                img.resizable().aspectRatio(contentMode: .fill)
            } placeholder: {
                Rectangle().foregroundStyle(AppColors.secondarySurface)
            }
        } else {
            Rectangle().foregroundStyle(AppColors.secondarySurface)
        }
    }
}
