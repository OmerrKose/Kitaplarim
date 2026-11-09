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

    private var filteredBooks: [Book] {
        viewModel.filteredBooks(books)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: AppSpacing.md) {
                // Quick Status Filter Pills
                ScrollView(.horizontal, showsIndicators: false) {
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
                            let count = books.filter { $0.status == status }.count
                            FilterChip(
                                title: "\(status.localizedTitle) (\(count))",
                                systemImage: status.icon,
                                isSelected: viewModel.selectedStatus == status && !viewModel.showOnlyLoaned
                            ) {
                                viewModel.showOnlyLoaned = false
                                viewModel.selectedStatus = viewModel.selectedStatus == status ? nil : status
                            }
                        }
                        let loanedCount = books.filter { $0.isLoaned }.count
                        FilterChip(
                            title: "Ödünçte (\(loanedCount))",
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

                if filteredBooks.isEmpty {
                    ContentUnavailableView.search(text: viewModel.searchText)
                        .padding(.top, 40)
                } else {
                    LibraryContentView(
                        books: books,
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
        .navigationTitle(customTitle != nil ? "\(customTitle!) (\(filteredBooks.count))" : "Tüm Kitaplar (\(filteredBooks.count))")
        .navigationBarTitleDisplayMode(.inline)
        .transparentNavigationBar()
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                // Görünüm (Display Mode & Grouping) Menu
                Menu {
                    Section("Görünüm") {
                        Picker("Görünüm", selection: $viewModel.displayMode) {
                            ForEach(LibraryViewModel.DisplayMode.allCases) { mode in
                                Label(mode.rawValue, systemImage: mode.icon)
                                    .tag(mode)
                            }
                        }
                    }
                    Section("Grupla") {
                        Picker("Gruplama", selection: $viewModel.groupingMode) {
                            ForEach(LibraryViewModel.GroupingMode.allCases) { mode in
                                Label(mode.rawValue, systemImage: mode.icon)
                                    .tag(mode)
                            }
                        }
                    }
                } label: {
                    Image(systemName: viewModel.displayMode.icon)
                        .foregroundStyle(AppColors.primary)
                }
                .accessibilityLabel("Görünüm")

                // Filtrele ve Sırala Menu
                Menu {
                    Section("Sırala") {
                        Picker("Sıralama", selection: $viewModel.sortOption) {
                            ForEach(LibraryViewModel.SortOption.allCases) { option in
                                Label(option.title, systemImage: option.icon)
                                    .tag(option)
                            }
                        }
                    }
                    Section("Filtrele") {
                        Picker("Okuma Durumu", selection: $viewModel.selectedStatus) {
                            Label("Tüm Durumlar", systemImage: "line.3.horizontal.decrease")
                                .tag(nil as ReadingStatus?)
                            ForEach(ReadingStatus.allCases) { status in
                                Label(status.localizedKey, systemImage: status.icon)
                                    .tag(status as ReadingStatus?)
                            }
                        }
                        Toggle(isOn: $viewModel.showOnlyLoaned) {
                            Label("Ödünçte", systemImage: "arrow.right.circle")
                        }
                    }
                } label: {
                    let isFiltered = viewModel.isFiltered
                    Image(systemName: isFiltered ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                        .foregroundStyle(AppColors.primary)
                        .opacity(isFiltered ? 1.0 : 0.7)
                }
                .accessibilityLabel("Filtrele ve Sırala")
            }
        }
    }
}
