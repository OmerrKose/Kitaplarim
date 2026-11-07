//
//  BookshelfRowView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.08.2026.
//

import SwiftUI

/// A clean, minimalist virtual bookshelf row showcasing books standing on a floating shelf ledge.
struct BookshelfRowView: View {
    let books: [Book]
    let onSelect: (Book) -> Void
    let onDetail: (Book) -> Void
    let onEdit: (Book) -> Void
    let onDelete: (Book) -> Void
    @State private var bookToDelete: Book? = nil

    var body: some View {
        VStack(spacing: 0) {
            // ─── Books standing on the shelf ─────────────────────────
            HStack(alignment: .bottom, spacing: 16) {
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
                            bookToDelete = book
                        } label: {
                            Label("Sil", systemImage: "trash")
                        }
                    }
                }

                // Invisible alignment spacers if row has fewer than 3 books
                if books.count < 3 {
                    ForEach(0..<(3 - books.count), id: \.self) { _ in
                        Spacer()
                            .frame(width: 98, height: 146)
                    }
                }
            }
            .padding(.horizontal, 20)
            .offset(y: 2)
            .zIndex(1)

            // ─── Minimalist Shelf Ledge ──────────────────────────────
            minimalShelfLedge
                .zIndex(0)
        }
        .padding(.vertical, 6)
        .destructiveConfirmation(
            item: $bookToDelete,
            title: { (b: Book) in "\"\(b.title)\" silinsin mi?" },
            message: { (_: Book) in "Kitap, notları ve alıntılarıyla birlikte kalıcı olarak silinir." },
            confirmTitle: "Kitabı Sil"
        ) { book in
            onDelete(book)
        }
    }

    // MARK: - Individual Book Cover on Shelf
    private func bookshelfBookItem(_ book: Book) -> some View {
        ZStack(alignment: .bottom) {
            BookCoverView(
                book: book,
                width: 98,
                height: 146,
                cornerRadius: 2,
                statusRibbon: book.status
            )

            // Bookmark progress bar along bottom of cover for reading books
            if book.status == .reading, let total = book.pageCount, let curr = book.currentPage, total > 0 {
                BookmarkProgressBar(
                    progress: Double(curr) / Double(total),
                    height: 2.5,
                    ribbonSize: CGSize(width: 5, height: 8)
                )
                .frame(width: 86)
                .padding(.bottom, 6)
            }
        }
    }

    // MARK: - Minimalist Shelf Ledge Construction
    private var minimalShelfLedge: some View {
        VStack(spacing: 0) {
            // Clean floating shelf bar
            RoundedRectangle(cornerRadius: 3)
                .fill(Color(.separator).opacity(0.65))
                .frame(height: 5)

            // Soft drop shadow under the ledge
            LinearGradient(
                colors: [Color.black.opacity(0.08), Color.clear],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 8)
        }
        .padding(.horizontal, 14)
    }
}
