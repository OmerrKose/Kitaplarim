//
//  AllBooksLibraryView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.10.2026.
//

import SwiftUI

// MARK: - Full Catalog View (For Browsing Hundreds of Books)
struct AllBooksLibraryView: View {
    let books: [Book]
    var customTitle: String? = nil
    let onSelect: (Book) -> Void
    let onEdit: (Book) -> Void
    let onDelete: (Book) -> Void
    let onStartSession: (Book) -> Void
    let onIncrementProgress: (Book, Int) -> Void
    @State private var viewModel = LibraryViewModel()

    var body: some View {
        let filteredBooks = viewModel.filteredBooks(books)
        ScrollView {
            VStack(spacing: AppSpacing.md) {
                statusFilterChips

                if filteredBooks.isEmpty {
                    ContentUnavailableView.search(text: viewModel.searchText)
                        .padding(.top, 40)
                } else {
                    LibraryContentView(
                        filteredBooks: filteredBooks,
                        searchText: viewModel.searchText,
                        displayMode: viewModel.displayMode,
                        groupingMode: viewModel.groupingMode,
                        onSelect: onSelect,
                        onEdit: onEdit,
                        onDelete: onDelete,
                        onStartSession: onStartSession,
                        onIncrementProgress: onIncrementProgress
                    )
                }
                Spacer(minLength: 24)
            }
            .padding(.vertical, 8)
        }
        .paperBackground()
        .searchable(text: $viewModel.searchText, prompt: "Tüm kitaplarda ara...")
        .navigationTitle("\(customTitle ?? "Tüm Kitaplar") (\(filteredBooks.count))")
        .navigationBarTitleDisplayMode(.inline)
        .transparentNavigationBar()
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                LibraryDisplayMenu(viewModel: viewModel)
                LibraryFilterSortMenu(viewModel: viewModel)
            }
        }
    }

    // MARK: - Quick Status Filter Pills
    private var statusFilterChips: some View {
        let counts = bookCounts()
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                FilterChip(
                    title: "Tümü (\(books.count))",
                    systemImage: "books.vertical.fill",
                    isSelected: viewModel.selectedStatus == nil && !viewModel.showOnlyLoaned
                ) {
                    viewModel.selectedStatus = nil
                    viewModel.showOnlyLoaned = false
                }
                ForEach(ReadingStatus.allCases) { status in
                    FilterChip(
                        title: "\(status.localizedTitle) (\(counts.byStatus[status, default: 0]))",
                        systemImage: status.icon,
                        isSelected: viewModel.selectedStatus == status && !viewModel.showOnlyLoaned
                    ) {
                        viewModel.showOnlyLoaned = false
                        viewModel.selectedStatus = viewModel.selectedStatus == status ? nil : status
                    }
                }
                FilterChip(
                    title: "Ödünçte (\(counts.loaned))",
                    systemImage: "arrow.right.circle.fill",
                    isSelected: viewModel.showOnlyLoaned
                ) {
                    viewModel.showOnlyLoaned.toggle()
                    if viewModel.showOnlyLoaned {
                        viewModel.selectedStatus = nil
                    }
                }
            }
            .padding(.horizontal, AppSpacing.md)
        }
    }

    /// Per-status and loaned counts in a single pass over the books.
    private func bookCounts() -> (byStatus: [ReadingStatus: Int], loaned: Int) {
        books.reduce(into: (byStatus: [ReadingStatus: Int](), loaned: 0)) { counts, book in
            counts.byStatus[book.status, default: 0] += 1
            if book.isLoaned {
                counts.loaned += 1
            }
        }
    }
}
