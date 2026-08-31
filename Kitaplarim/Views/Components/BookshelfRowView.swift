//
//  BookshelfRowView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.08.2026.
//

import SwiftUI

/// A realistic 3D virtual bookshelf row showcasing books standing on a wooden/acrylic shelf plank.
struct BookshelfRowView: View {
    let books: [Book]
    let onSelect: (Book) -> Void
    let onDetail: (Book) -> Void
    let onEdit: (Book) -> Void
    let onDelete: (Book) -> Void

    var body: some View {
        VStack(spacing: 0) {
            // ─── Books standing on the shelf ─────────────────────────
            HStack(alignment: .bottom, spacing: 18) {
                ForEach(books) { book in
                    Button {
                        onSelect(book)
                    } label: {
                        bookshelfBookItem(book)
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button { onDetail(book) } label: {
                            Label("Detayları Gör", systemImage: "book")
                        }
                        Button { onEdit(book) } label: {
                            Label("Düzenle", systemImage: "pencil")
                        }
                        Divider()
                        Button(role: .destructive) {
                            onDelete(book)
                        } label: {
                            Label("Sil", systemImage: "trash")
                        }
                    }
                }

                // If less than 3 books in the row, add invisible spacers to align properly
                if books.count < 3 {
                    ForEach(0..<(3 - books.count), id: \.self) { _ in
                        Spacer()
                            .frame(width: 96, height: 145)
                    }
                }
            }
            .padding(.horizontal, 20)
            .offset(y: 4) // Align book bottoms directly with the shelf surface
            .zIndex(1)

            // ─── Realistic 3D Shelf Plank ────────────────────────────
            shelfPlankView
                .zIndex(0)
        }
        .padding(.vertical, 8)
    }

    // MARK: - Individual 3D Book on Shelf
    private func bookshelfBookItem(_ book: Book) -> some View {
        ZStack(alignment: .topTrailing) {
            // Book cover with 3D spine gradient & depth shadow
            ZStack {
                BookCoverView(
                    book: book,
                    width: 96,
                    height: 144,
                    cornerRadius: 6,
                    shadowRadius: 8,
                    shadowY: 6
                )

                // Spine depth overlay (left edge shadow)
                HStack {
                    LinearGradient(
                        colors: [Color.black.opacity(0.3), Color.clear],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: 10)
                    Spacer()
                }
                .clipShape(RoundedRectangle(cornerRadius: 6))
            }
            .frame(width: 96, height: 144)

            // Live progress badge / status ribbon
            if book.status == .reading, let total = book.pageCount, let curr = book.currentPage, total > 0 {
                let ratio = min(1.0, Double(curr) / Double(total))
                let color = Color.readingProgressColor(for: ratio)
                Text("%\(Int(ratio * 100))")
                    .font(.system(size: 9, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2.5)
                    .background(color)
                    .clipShape(Capsule())
                    .shadow(color: .black.opacity(0.2), radius: 2, x: 0, y: 1)
                    .padding(5)
            } else if book.status == .read {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 14))
                    .foregroundStyle(.green)
                    .background(Circle().fill(.white).frame(width: 12, height: 12))
                    .padding(5)
            }
        }
    }

    // MARK: - Shelf Plank Construction
    private var shelfPlankView: some View {
        VStack(spacing: 0) {
            // Top Shelf Surface Ledge (glossy highlight)
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [
                            Color(white: 0.85).opacity(0.8),
                            Color(white: 0.70).opacity(0.8)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(height: 3)

            // Front Shelf Face (wooden / frosted slab)
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [
                            Color(white: 0.78),
                            Color(white: 0.62)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(height: 12)
                .overlay(
                    // Subtle wood/glass grain edge lines
                    VStack {
                        Divider().opacity(0.3)
                        Spacer()
                    }
                )

            // Drop Shadow underneath the shelf
            LinearGradient(
                colors: [Color.black.opacity(0.22), Color.clear],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 10)
        }
        .padding(.horizontal, 10)
    }
}
