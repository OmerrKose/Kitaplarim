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
    @State private var coverMode: CoverMode
    @State private var isIconGridExpanded: Bool = false   // collapses after pick

    enum CoverMode: String, CaseIterable {
        case icon  = "Simge"
        case photo = "Fotoğraf"
    }

    // Curated color palette for icons
    let iconColors: [(name: String, color: Color)] = [
        ("Indigo",  .indigo),
        ("Blue",    .blue),
        ("Purple",  .purple),
        ("Pink",    .pink),
        ("Red",     .red),
        ("Orange",  .orange),
        ("Yellow",  .yellow),
        ("Green",   .green),
        ("Mint",    .mint),
        ("Teal",    .teal),
        ("Cyan",    .cyan),
        ("Brown",   .brown),
    ]

    let availableSymbols: [(category: String, symbols: [String])] = [
        ("Reading", [
            "book.fill", "book.closed.fill", "books.vertical.fill", "book.pages.fill",
            "bookmark.fill", "text.book.closed.fill", "magazine.fill", "newspaper.fill"
        ]),
        ("Feelings", [
            "heart.fill", "star.fill", "flame.fill", "bolt.fill",
            "sun.max.fill", "moon.fill", "sparkles", "wand.and.stars"
        ]),
        ("Categories", [
            "graduationcap.fill", "brain.fill", "lightbulb.fill", "map.fill",
            "globe.europe.africa.fill", "camera.fill", "music.note", "film.fill"
        ]),
        ("Lists & Tasks", [
            "list.bullet.circle.fill", "checklist", "tray.full.fill", "folder.fill",
            "archivebox.fill", "doc.fill", "pin.fill", "flag.fill"
        ]),
        ("People & Life", [
            "person.fill", "person.2.fill", "figure.walk", "house.fill",
            "gift.fill", "trophy.fill", "medal.fill", "rosette"
        ]),
        ("Nature & More", [
            "leaf.fill", "tree.fill", "hare.fill", "tortoise.fill",
            "pawprint.fill", "cloud.fill", "drop.fill", "snowflake"
        ])
    ]

    init(list: LibraryList) {
        self.list = list
        _name = State(initialValue: list.name)
        _symbolName = State(initialValue: list.symbolName)
        // Load saved color from UserDefaults (fallback: indigo)
        let savedHex = UserDefaults.standard.string(forKey: "listColor_\(list.id.uuidString)")
        _symbolColor = State(initialValue: savedHex.flatMap { Color(hex: $0) } ?? .indigo)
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
                // MARK: Cover Preview
                Section {
                    VStack(spacing: 16) {
                        coverPreview

                        Picker("Kapat Türü", selection: $coverMode) {
                            ForEach(CoverMode.allCases, id: \.self) { mode in
                                Label(mode.rawValue,
                                      systemImage: mode == .icon ? "square.grid.2x2" : "photo")
                                    .tag(mode)
                            }
                        }
                        .pickerStyle(.segmented)

                        if coverMode == .photo {
                            photoPickerRow
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                }

                // MARK: Icon Grid (collapsible, only in icon mode)
                if coverMode == .icon {
                    Section {
                        // Header tap to expand/collapse
                        Button {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                isIconGridExpanded.toggle()
                            }
                        } label: {
                            HStack {
                                Image(systemName: symbolName)
                                    .foregroundStyle(symbolColor)
                                    .frame(width: 28)
                                Text("Simge Değiştir")
                                    .foregroundStyle(.primary)
                                Spacer()
                                Image(systemName: isIconGridExpanded ? "chevron.up" : "chevron.down")
                                    .foregroundStyle(.secondary)
                                    .font(.caption)
                            }
                        }

                        if isIconGridExpanded {
                            ForEach(availableSymbols, id: \.category) { group in
                                VStack(alignment: .leading, spacing: 8) {
                                    Text(group.category)
                                        .font(.caption.bold())
                                        .foregroundStyle(.secondary)
                                        .padding(.top, 6)

                                    LazyVGrid(
                                        columns: Array(repeating: GridItem(.flexible()), count: 6),
                                        spacing: 10
                                    ) {
                                        ForEach(group.symbols, id: \.self) { symbol in
                                            iconCell(symbol)
                                        }
                                    }
                                }
                            }
                        }
                    } header: {
                        Text("Simge")
                    }

                    // Icon color picker
                    Section("Simge Rengi") {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(iconColors, id: \.name) { item in
                                    Button {
                                        withAnimation(.spring(response: 0.2)) {
                                            symbolColor = item.color
                                            selectedColorName = item.name
                                        }
                                    } label: {
                                        ZStack {
                                            Circle()
                                                .fill(item.color)
                                                .frame(width: 32, height: 32)
                                            if selectedColorName == item.name {
                                                Image(systemName: "checkmark")
                                                    .font(.caption.bold())
                                                    .foregroundStyle(.white)
                                            }
                                        }
                                        .shadow(color: item.color.opacity(0.4), radius: 3)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.vertical, 6)
                        }
                        .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
                    }
                }

                // MARK: List Details
                Section("Liste Detayları") {
                    HStack(spacing: 12) {
                        Image(systemName: "text.cursor").foregroundStyle(.indigo).frame(width: 22)
                        TextField("Liste Adı", text: $name)
                    }
                }

                // MARK: Books
                Section("Kitaplar") {
                    if let books = list.books, !books.isEmpty {
                        ForEach(books) { book in
                            HStack(spacing: 12) {
                                BookCoverView(book: book, width: 34, height: 50, cornerRadius: 2, shadowRadius: 2, statusRibbon: book.status)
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
            .scrollContentBackground(.hidden)
            .paperBackground()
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
        }
    }

    // MARK: - Cover Preview

    @ViewBuilder
    private var coverPreview: some View {
        ZStack {
            if coverMode == .photo, let data = coverImageData, let ui = UIImage(data: data) {
                Image(uiImage: ui)
                    .resizable().aspectRatio(contentMode: .fill)
                    .frame(width: 120, height: 120)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .shadow(radius: 6)
            } else {
                RoundedRectangle(cornerRadius: 20)
                    .fill(symbolColor.opacity(0.15))
                    .frame(width: 120, height: 120)
                    .shadow(radius: 4)
                    .overlay {
                        Image(systemName: symbolName)
                            .font(.system(size: 52))
                            .foregroundStyle(symbolColor)
                    }
            }
        }
    }

    @ViewBuilder
    private var photoPickerRow: some View {
        HStack(spacing: 12) {
            PhotosPicker(selection: $selectedPhoto, matching: .images) {
                Label(coverImageData == nil ? "Fotoğraflardan Seç" : "Fotoğrafı Değiştir",
                      systemImage: "photo.on.rectangle.angled")
            }
            .buttonStyle(.bordered)

            if coverImageData != nil {
                Button(role: .destructive) {
                    withAnimation { coverImageData = nil; selectedPhoto = nil }
                } label: {
                    Image(systemName: "trash")
                }
                .buttonStyle(.bordered)
            }
        }
    }

    private func iconCell(_ symbol: String) -> some View {
        let isSelected = symbolName == symbol
        return Button {
            withAnimation(.spring(response: 0.2, dampingFraction: 0.65)) {
                symbolName = symbol
                // Auto-collapse after picking
                if isIconGridExpanded {
                    withAnimation(.spring(response: 0.35)) {
                        isIconGridExpanded = false
                    }
                }
            }
        } label: {
            Image(systemName: symbol)
                .font(.title2)
                .frame(width: 44, height: 44)
                .foregroundStyle(isSelected ? .white : symbolColor)
                .background(isSelected ? symbolColor : symbolColor.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(symbolColor.opacity(isSelected ? 0 : 0.2), lineWidth: 1)
                )
                .scaleEffect(isSelected ? 1.1 : 1.0)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Save

    private func saveChanges() {
        list.name = name
        list.symbolName = symbolName
        list.coverImageData = coverMode == .photo ? coverImageData : nil
        // Persist icon color
        if let hex = symbolColor.toHex() {
            UserDefaults.standard.set(hex, forKey: "listColor_\(list.id.uuidString)")
        }
    }

    private func deleteBooks(at offsets: IndexSet) {
        guard let books = list.books else { return }
        let toRemove = offsets.map { books[$0] }
        ListMembership.remove(books: toRemove, from: list, in: modelContext)
    }
}
