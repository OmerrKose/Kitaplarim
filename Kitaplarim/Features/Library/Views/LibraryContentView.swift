//
//  LibraryContentView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.09.2026.
//

import SwiftUI
import SwiftData

struct LibraryContentView: View {
    let filteredBooks: [Book]
    let searchText: String
    let displayMode: LibraryViewModel.DisplayMode
    let groupingMode: LibraryViewModel.GroupingMode
    let onSelect: (Book) -> Void
    let onEdit: (Book) -> Void
    let onDelete: (Book) -> Void
    let onStartSession: (Book) -> Void
    let onIncrementProgress: (Book, Int) -> Void

    private let gridColumns = [
        GridItem(.adaptive(minimum: 150, maximum: 200), spacing: AppSpacing.md)
    ]

    @State private var bookToDelete: Book? = nil
    @State private var cachedGroups: [(title: String, books: [Book])] = []

    private var groupingCacheKey: Int {
        guard groupingMode != .all else { return 0 }
        var hasher = Hasher()
        hasher.combine(groupingMode)
        hasher.combine(filteredBooks.count)
        for book in filteredBooks {
            hasher.combine(book.id)
            hasher.combine(book.updatedAt)
        }
        return hasher.finalize()
    }

    var body: some View {
        Group {
            if groupingMode != .all {
                groupedSectionsView(cachedGroups)
            } else {
                switch displayMode {
                case .list:
                    scrollListView
                case .grid:
                    scrollGridView
                case .covers:
                    scrollCoversView
                }
            }
        }
        .onChange(of: groupingCacheKey, initial: true) { _, _ in
            cachedGroups = groupingMode == .all
                ? []
                : LibraryViewModel.groups(for: groupingMode, in: filteredBooks)
        }
        .animation(AppAnimation.spring, value: displayMode)
        .animation(AppAnimation.spring, value: groupingMode)
        .bookDeletionConfirmation(item: $bookToDelete, onDelete: onDelete)
    }

    // MARK: - List Mode (Unified List Container with Spaced Rows)
    private var scrollListView: some View {
        LazyVStack(spacing: 0) {
            ForEach(Array(filteredBooks.enumerated()), id: \.element.id) { index, book in
                LibraryBookRow(
                    book: book,
                    searchText: searchText,
                    onSelect: { onSelect(book) },
                    onQuickIncrement: book.status == .reading ? {
                        onIncrementProgress(book, 10)
                    } : nil,
                    onStartSession: book.status == .reading ? {
                        onStartSession(book)
                    } : nil
                )
                .padding(.horizontal, AppSpacing.md)
                .padding(.vertical, 12)
                .contextMenu {
                    bookContextMenu(book: book)
                }

                if index < filteredBooks.count - 1 {
                    Divider()
                        .padding(.leading, 82)
                        .padding(.trailing, AppSpacing.md)
                }
            }
        }
        .padding(.vertical, 6)
        .appCardSurface()
        .padding(.horizontal, AppSpacing.md)
    }

    // MARK: - Grid Mode
    private var scrollGridView: some View {
        LazyVGrid(columns: gridColumns, alignment: .leading, spacing: AppSpacing.md) {
            ForEach(filteredBooks) { book in
                Button {
                    onSelect(book)
                } label: {
                    LibraryBookCard(book: book)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                }
                .buttonStyle(.plain)
                .contextMenu {
                    bookContextMenu(book: book)
                }
            }
        }
        .padding(.horizontal, AppSpacing.md)
    }

    // MARK: - Bookshelf Mode
    private var scrollCoversView: some View {
        let rows = stride(from: 0, to: filteredBooks.count, by: 3).map {
            Array(filteredBooks[$0..<Swift.min($0 + 3, filteredBooks.count)])
        }

        return VStack(spacing: 8) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, chunk in
                BookshelfRowView(
                    books: chunk,
                    onSelect: onSelect,
                    onDetail: onSelect,
                    onEdit: onEdit,
                    onDelete: onDelete
                )
            }
        }
        .padding(.top, 4)
    }

    // MARK: - Grouped View
    private func groupedSectionsView(_ groups: [(title: String, books: [Book])]) -> some View {
        LazyVStack(spacing: AppSpacing.md) {
            ForEach(groups, id: \.title) { group in
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        Text(group.title)
                            .font(AppTypography.headline)
                            .foregroundStyle(AppColors.textPrimary)
                        Spacer()
                        Text("\(group.books.count) kitap")
                            .font(AppTypography.captionBold)
                            .foregroundStyle(AppColors.primary)
                    }
                    .padding(.horizontal, AppSpacing.md)
                    .padding(.vertical, 12)

                    Divider().padding(.horizontal, AppSpacing.md)

                    ForEach(Array(group.books.enumerated()), id: \.element.id) { index, book in
                        LibraryBookRow(
                            book: book,
                            searchText: searchText,
                            onSelect: { onSelect(book) },
                            onQuickIncrement: book.status == .reading ? {
                                onIncrementProgress(book, 10)
                            } : nil,
                            onStartSession: book.status == .reading ? {
                                onStartSession(book)
                            } : nil
                        )
                        .padding(.horizontal, AppSpacing.md)
                        .padding(.vertical, 10)
                        .contextMenu {
                            bookContextMenu(book: book)
                        }
                        if index < group.books.count - 1 {
                            Divider()
                                .padding(.leading, 82)
                                .padding(.trailing, AppSpacing.md)
                        }
                    }
                }
                .background(AppColors.card)
                .clipShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
                .appShadow(AppShadow.subtle)
                .padding(.horizontal, AppSpacing.md)
            }
        }
    }

    // MARK: - Context Menu
    @ViewBuilder
    private func bookContextMenu(book: Book) -> some View {
        if book.status == .reading {
            let remaining = (book.pageCount ?? 0) - (book.currentPage ?? 0)
            let stepDelta = (book.pageCount != nil && remaining > 0 && remaining < 10) ? remaining : 10
            let stepLabel = (book.pageCount != nil && remaining > 0 && remaining <= 10)
                ? (remaining == 1 ? "Kitabı Bitir (+1 sayfa)" : "+\(remaining) Sayfa (Bitir)")
                : "+10 Sayfa İlerle"

            Button {
                onStartSession(book)
            } label: {
                Label("Başlat", systemImage: "play.fill")
            }
            Button {
                onIncrementProgress(book, stepDelta)
            } label: {
                Label(stepLabel, systemImage: "plus.circle")
            }
            Divider()
        }
        Button { onSelect(book) } label: {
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
