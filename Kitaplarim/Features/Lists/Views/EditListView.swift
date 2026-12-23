//
//  EditListView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import SwiftUI
import SwiftData
import PhotosUI

struct EditListView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Bindable var list: LibraryList

    @State private var name: String
    @State private var symbolName: String
    @State private var symbolColor: Color
    @State private var selectedColorName: String   // tracks which color pill is highlighted
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var coverImageData: Data?
    @State private var showBookSelection = false
    @State private var toast: ToastMessage? = nil
    @State private var coverMode: ListCoverMode
    @State private var isIconGridExpanded: Bool = false   // collapses after pick


    init(list: LibraryList) {
        self.list = list
        _name = State(initialValue: list.name)
        _symbolName = State(initialValue: list.symbolName)
        // Load saved color from UserDefaults (fallback: indigo)
        let savedHex = UserDefaults.standard.string(forKey: "listColor_\(list.id.uuidString)")
        _symbolColor = State(initialValue: savedHex.flatMap { Color(hex: $0) } ?? AppColors.primary)
        // We don't need to precisely match the saved color to a name on init;
        // selectedColorName is only used for the checkmark and will update when user taps a swatch.
        _selectedColorName = State(initialValue: "Indigo")
        _coverImageData = State(initialValue: list.coverImageData)
        _coverMode = State(initialValue: list.coverImageData != nil ? .photo : .icon)
        _isIconGridExpanded = State(initialValue: false)
    }

    var body: some View {
        NavigationStack {
            Form {
                Group {
                // MARK: Cover Preview
                EditListCoverSection(
                    coverMode: $coverMode,
                    coverImageData: $coverImageData,
                    selectedPhoto: $selectedPhoto,
                    symbolName: symbolName,
                    symbolColor: symbolColor
                )

                // MARK: Icon Grid (collapsible, only in icon mode)
                if coverMode == .icon {
                    EditListIconPickerSection(
                        symbolName: $symbolName,
                        symbolColor: $symbolColor,
                        selectedColorName: $selectedColorName,
                        isIconGridExpanded: $isIconGridExpanded
                    )
                }

                // MARK: List Details
                Section("Liste Detayları") {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Liste Adı")
                            .font(AppTypography.captionBold)
                            .foregroundStyle(AppColors.textSecondary)
                        HStack(spacing: 12) {
                            Image(systemName: "text.cursor").foregroundStyle(AppColors.primary).frame(width: 22)
                            TextField("Liste Adı", text: $name)
                        }
                    }
                    .padding(.vertical, 2)
                }

                // MARK: Books
                Section("Kitaplar") {
                    if let books = list.books, !books.isEmpty {
                        ForEach(books) { book in
                            HStack(spacing: 12) {
                                BookCoverView(book: book, width: 34, height: 50, shadowRadius: 2)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(book.title)
                                        .font(.subheadline.bold())
                                        .lineLimit(1)
                                    if !book.authors.isEmpty {
                                        Text(book.authors.joined(separator: ", "))
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(1)
                                    }
                                }
                            }
                            .padding(.vertical, 2)
                        }
                        .onDelete(perform: deleteBooks)
                    } else {
                        Text("Bu listede henüz kitap yok").foregroundStyle(.secondary)
                    }
                    Button {
                        showBookSelection = true
                    } label: {
                        Label("Kitap Ekle", systemImage: "plus.circle")
                    }
                }
                }
                // Warm card rows instead of the cool system gray.
                .listRowBackground(AppColors.card)
            }
            .paperListBackground()
            .navigationTitle("Listeyi Düzenle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("İptal") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") { saveChanges(); dismiss() }
                        .disabled(name.isEmpty || name.count > LibraryList.maxNameLength)
                }
            }
            .sheet(isPresented: $showBookSelection) {
                BookSelectionView(list: list)
                    .appColorScheme()
            }
            .onChange(of: selectedPhoto) { _, newValue in
                Task {
                    if let data = try? await newValue?.loadTransferable(type: Data.self),
                       let uiImage = UIImage(data: data),
                       let compressed = uiImage.jpegData(compressionQuality: 0.7) {
                        await MainActor.run { coverImageData = compressed }
                    }
                }
            }
            .onChange(of: coverMode) { _, newMode in
                if newMode == .icon { coverImageData = nil; selectedPhoto = nil }
            }
            .logViewAppearance("EditListView")
            .toast($toast)
        }
    }


    // MARK: - Save

    private func saveChanges() {
        let newCover = coverMode == .photo ? coverImageData : nil
        if list.coverImageData != newCover {
            list.coverImageData = newCover
            list.coverUpdatedAt = newCover != nil ? Date() : nil
        }
        list.name = name
        list.symbolName = symbolName
        // Persist icon color
        if let hex = symbolColor.toHex() {
            list.hexColor = hex
            UserDefaults.standard.set(hex, forKey: "listColor_\(list.id.uuidString)")
        }
        list.touch()
        ListSyncHelper.saveAndSync(context: modelContext, logMessage: "Failed to save edited list")
    }

    private func deleteBooks(at offsets: IndexSet) {
        guard let books = list.books else { return }
        let toRemove = offsets.map { books[$0] }
        guard !toRemove.isEmpty else { return }
        ListMembership.remove(books: toRemove, from: list, in: modelContext)
        let label = toRemove.count == 1 ? "\"\(toRemove[0].title)\" listeden çıkarıldı" : "\(toRemove.count) kitap listeden çıkarıldı"
        toast = ToastMessage(
            message: label,
            type: .info,
            actionTitle: "Geri Al",
            onAction: { [modelContext, list] in
                for book in toRemove {
                    ListMembership.add(book: book, to: list, in: modelContext)
                }
            }
        )
    }
}
