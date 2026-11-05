//
//  BookSelectionView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import SwiftUI
import SwiftData

struct BookSelectionView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Book.title) private var allBooks: [Book]

    let list: LibraryList
    var onAdd: (([Book]) -> Void)? = nil
    var onSave: (([Book]) -> Void)? = nil

    @State private var newlySelectedBooks: Set<Book> = []
    @State private var searchText = ""

    private var existingBookIDs: Set<UUID> {
        Set((list.books ?? []).map(\.id))
    }

    private var filteredBooks: [Book] {
        guard !searchText.isEmpty else { return allBooks }
        let q = searchText.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
        return allBooks.filter { book in
            book.title.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current).contains(q) ||
            book.authors.contains { author in
                author.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current).contains(q)
            } ||
            (book.publisher ?? "").folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current).contains(q)
        }
    }

    init(
        list: LibraryList,
        onAdd: (([Book]) -> Void)? = nil,
        onSave: (([Book]) -> Void)? = nil
    ) {
        self.list = list
        self.onAdd = onAdd
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(filteredBooks) { book in
                    let isAlreadyInList = existingBookIDs.contains(book.id)
                    let isNewlySelected = newlySelectedBooks.contains(book)

                    bookRow(book, isAlreadyInList: isAlreadyInList, isNewlySelected: isNewlySelected)
                        .listRowBackground(AppColors.card)
                }
            }
            .scrollContentBackground(.hidden)
            .paperBackground()
            .overlay {
                if allBooks.isEmpty {
                    ContentUnavailableView {
                        Label("Kütüphaneniz Boş", systemImage: "books.vertical")
                    } description: {
                        Text("Listeye eklemek için kütüphanenizde henüz kitap bulunmuyor.")
                    }
                } else if !searchText.isEmpty && filteredBooks.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                }
            }
            .searchable(text: $searchText, prompt: "Kitap, yazar veya yayınevi ara...")
            .navigationTitle("Kitap Ekle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("İptal") { dismiss() }
                }

                ToolbarItem(placement: .confirmationAction) {
                    let count = newlySelectedBooks.count
                    let title = count > 0 ? "Ekle (\(count))" : "Ekle"
                    Button(title) {
                        confirmSelection()
                    }
                    .fontWeight(.semibold)
                    .disabled(newlySelectedBooks.isEmpty)
                    .accessibilityLabel(count > 0 ? "\(count) kitabı listeye ekle" : "Kitap ekle")
                }
            }
            .logViewAppearance("BookSelectionView")
        }
    }

    // MARK: - Subviews

    @ViewBuilder
    private func bookRow(_ book: Book, isAlreadyInList: Bool, isNewlySelected: Bool) -> some View {
        HStack(spacing: AppSpacing.sm + 4) {
            BookCoverView(book: book, width: 44, height: 64, cornerRadius: 2, statusRibbon: book.status)

            VStack(alignment: .leading, spacing: AppSpacing.xxs) {
                Text(book.title)
                    .font(AppTypography.bookTitle)
                    .foregroundStyle(isAlreadyInList ? AppColors.secondaryText : AppColors.primaryText)
                    .lineLimit(2)
                    .lineSpacing(1.5)

                if !book.authors.isEmpty {
                    Text(book.authors.joined(separator: ", "))
                        .font(AppTypography.bookAuthor)
                        .foregroundStyle(AppColors.secondaryText)
                        .lineLimit(1)
                }

                HStack(spacing: AppSpacing.xs) {
                    if let pages = book.pageCount, pages > 0 {
                        Text("\(pages) sf")
                            .font(AppTypography.captionSmall)
                            .foregroundStyle(AppColors.tertiaryText)
                    }
                    if let genre = book.genre ?? book.categories?.first, !genre.isEmpty {
                        Text("• \(genre)")
                            .font(AppTypography.captionSmall)
                            .foregroundStyle(AppColors.tertiaryText)
                            .lineLimit(1)
                    }
                }
            }

            Spacer(minLength: AppSpacing.sm)

            if isAlreadyInList {
                HStack(spacing: AppSpacing.xs) {
                    Text("Listede")
                        .font(AppTypography.captionSmall.weight(.medium))
                        .foregroundStyle(AppColors.secondaryText)
                        .padding(.horizontal, AppSpacing.xs + 2)
                        .padding(.vertical, AppSpacing.xxs)
                        .background(AppColors.secondarySurface)
                        .clipShape(RoundedRectangle(cornerRadius: AppRadius.xs, style: .continuous))

                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(AppColors.secondaryText.opacity(0.6))
                }
            } else if isNewlySelected {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(AppColors.accent)
            } else {
                Image(systemName: "circle")
                    .font(.system(size: 20))
                    .foregroundStyle(AppColors.tertiaryText)
            }
        }
        .padding(.vertical, AppSpacing.xxs)
        .contentShape(Rectangle())
        .opacity(isAlreadyInList ? 0.65 : 1.0)
        .disabled(isAlreadyInList)
        .onTapGesture {
            if !isAlreadyInList {
                toggleSelection(for: book)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabel(for: book, isAlreadyInList: isAlreadyInList, isNewlySelected: isNewlySelected))
        .accessibilityHint(isAlreadyInList ? "Bu kitap zaten bu listede yer alıyor." : (isNewlySelected ? "Seçimi kaldırmak için dokunun." : "Listeye eklemek için dokunun."))
        .accessibilityAddTraits(isAlreadyInList || isNewlySelected ? [.isSelected] : [])
    }

    // MARK: - Actions

    private func toggleSelection(for book: Book) {
        guard !existingBookIDs.contains(book.id) else { return }
        if newlySelectedBooks.contains(book) {
            newlySelectedBooks.remove(book)
        } else {
            newlySelectedBooks.insert(book)
        }
        HapticManager.selection()
    }

    private func confirmSelection() {
        guard !newlySelectedBooks.isEmpty else { return }
        let added = Array(newlySelectedBooks)
        ListMembership.add(books: added, to: list, in: modelContext)
        onAdd?(added)
        onSave?(added)
        dismiss()
    }

    // MARK: - Accessibility Helper

    private func accessibilityLabel(for book: Book, isAlreadyInList: Bool, isNewlySelected: Bool) -> String {
        var label = book.title
        if !book.authors.isEmpty {
            label += ", " + book.authors.joined(separator: ", ")
        }
        if isAlreadyInList {
            label += ", zaten bu listede"
        } else if isNewlySelected {
            label += ", seçildi"
        }
        return label
    }
}
