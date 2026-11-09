//
//  LibraryContentView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.09.2026.
//

import SwiftUI
import SwiftData

struct LibraryContentView: View {
    let books: [Book]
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

    @State private var cachedGroups: [(title: String, books: [Book])] = []
    @State private var bookToDelete: Book? = nil

    var body: some View {
        Group {
            if groupingMode != .all {
                groupedSectionsView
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
        .animation(AppAnimation.spring, value: displayMode)
        .animation(AppAnimation.spring, value: groupingMode)
        .onAppear {
            cachedGroups = computeGroupedData()
        }
        .onChange(of: filteredBooks) { _, _ in
            cachedGroups = computeGroupedData()
        }
        .onChange(of: groupingMode) { _, _ in
            cachedGroups = computeGroupedData()
        }
        .destructiveConfirmation(
            item: $bookToDelete,
            title: { (b: Book) in "\"\(b.title)\" silinsin mi?" },
            message: { (_: Book) in "Kitap, notları ve alıntılarıyla birlikte kalıcı olarak silinir." },
            confirmTitle: "Kitabı Sil"
        ) { book in
            onDelete(book)
        }
    }

    // MARK: - List Mode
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
        .background(AppColors.card)
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
        .appSubtleBorder(radius: AppRadius.card)
        .appShadow(AppShadow.subtle)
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
    private var groupedSectionsView: some View {
        let groups = (cachedGroups.isEmpty && !filteredBooks.isEmpty && groupingMode != .all)
            ? computeGroupedData()
            : cachedGroups
        return LazyVStack(spacing: AppSpacing.md) {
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

    private func computeGroupedData() -> [(title: String, books: [Book])] {
        var groups = [String: [Book]]()

        switch groupingMode {
        case .byAuthor:
            for book in filteredBooks {
                let authorList = book.authors.isEmpty ? ["Belirtilmemiş Yazar"] : book.authors
                for author in authorList {
                    let trimmed = author.trimmingCharacters(in: .whitespaces)
                    let name = trimmed.isEmpty ? "Belirtilmemiş Yazar" : trimmed
                    groups[name, default: []].append(book)
                }
            }
        case .byPublisher:
            for book in filteredBooks {
                let trimmed = book.publisher?.trimmingCharacters(in: .whitespaces) ?? ""
                let name = trimmed.isEmpty ? "Belirtilmemiş Yayınevi" : trimmed
                groups[name, default: []].append(book)
            }
        case .byCategory:
            for book in filteredBooks {
                let trimmed = (book.genre ?? book.categories?.first)?.trimmingCharacters(in: .whitespaces) ?? ""
                let name = trimmed.isEmpty ? "Kategorisiz" : trimmed
                groups[name, default: []].append(book)
            }
        case .bySeries:
            var seriesGroups = [String: [Book]]()
            var nonSeriesBooks: [Book] = []

            for book in filteredBooks {
                let trimmed = book.series?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                if trimmed.isEmpty {
                    nonSeriesBooks.append(book)
                } else {
                    seriesGroups[trimmed, default: []].append(book)
                }
            }

            var result: [(title: String, books: [Book])] = seriesGroups.map { key, groupBooks in
                let sortedBooks = groupBooks.sorted { SeriesOrder.areBooksOrderedBefore($0, $1) }
                return (title: key, books: sortedBooks)
            }.sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }

            if !nonSeriesBooks.isEmpty {
                let sortedNonSeries = nonSeriesBooks.sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
                result.append((title: "Serisiz", books: sortedNonSeries))
            }

            return result
        case .all:
            return []
        }

        return groups.map { (title: $0.key, books: $0.value) }
            .sorted { $0.title.localizedCompare($1.title) == .orderedAscending }
    }

    // MARK: - Context Menu
    @ViewBuilder
    private func bookContextMenu(book: Book) -> some View {
        if book.status == .reading {
            Button {
                onStartSession(book)
            } label: {
                Label("Başlat", systemImage: "play.fill")
            }
            Button {
                onIncrementProgress(book, 10)
            } label: {
                Label("+10 Sayfa İlerle", systemImage: "plus.circle")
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
