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
    @Bindable var list: LibraryList
    
    @State private var name: String
    @State private var symbolName: String
    @State private var showBookSelection = false
    
    // Cover Image
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var coverImageData: Data?
    @State private var useCustomCover: Bool
    
    let availableSymbols = [
        "list.bullet", "list.bullet.circle", "list.bullet.circle.fill",
        "bookmark", "bookmark.fill", "bookmark.circle", "bookmark.circle.fill",
        "star", "star.fill", "star.circle", "star.circle.fill",
        "heart", "heart.fill", "heart.circle", "heart.circle.fill",
        "book", "book.fill", "book.circle", "book.circle.fill",
        "person", "person.fill", "person.circle", "person.circle.fill"
    ]
    
    init(list: LibraryList) {
        self.list = list
        _name = State(initialValue: list.name)
        _symbolName = State(initialValue: list.symbolName)
        _coverImageData = State(initialValue: list.coverImageData)
        _useCustomCover = State(initialValue: list.coverImageData != nil)
    }
    
    
    var body: some View {
        NavigationStack {
            Form {
                // Cover Section
                Section("Cover") {
                    VStack(spacing: 16) {
                        coverPreview
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                }
                
                Section("List Details") {
                    TextField("List Name", text: $name)
                    
                    // Only show icon picker when not using custom cover
                    if !useCustomCover {
                        Picker("Icon", selection: $symbolName) {
                            ForEach(availableSymbols, id: \.self) { symbol in
                                Label(symbol, systemImage: symbol)
                                    .labelStyle(.iconOnly)
                                    .tag(symbol)
                            }
                        }
                        .pickerStyle(.navigationLink)
                    }
                }
                
                Section("Books") {
                    if let books = list.books, !books.isEmpty {
                        ForEach(books) { book in
                            Text(book.title)
                        }
                        .onDelete(perform: deleteBooks)
                    } else {
                        Text("No books in this list")
                            .foregroundStyle(.secondary)
                    }
                    
                    Button("Add Books") {
                        showBookSelection = true
                    }
                }
            }
            .navigationTitle("Edit List")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                print("EditListView opened - \(list.name)")
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveChanges()
                        dismiss()
                    }
                    .disabled(name.isEmpty || name.count > LibraryList.maxNameLength)
                }
            }
            .sheet(isPresented: $showBookSelection) {
                BookSelectionView(list: list)
            }
            .onChange(of: selectedPhoto) { oldValue, newValue in
                Task {
                    if let data = try? await newValue?.loadTransferable(type: Data.self) {
                        if let uiImage = UIImage(data: data),
                           let compressed = uiImage.jpegData(compressionQuality: 0.7) {
                            await MainActor.run {
                                coverImageData = compressed
                                useCustomCover = true
                            }
                        }
                    }
                }
            }
        }
    }
    
    // MARK: - Cover Preview
    
    @ViewBuilder
    private var coverPreview: some View {
        ZStack {
            if useCustomCover, let coverImageData, let uiImage = UIImage(data: coverImageData) {
                customCoverView(uiImage: uiImage)
            } else {
                iconCoverView
            }
        }
        .frame(maxWidth: .infinity)
    }
    
    @ViewBuilder
    private func customCoverView(uiImage: UIImage) -> some View {
        Image(uiImage: uiImage)
            .resizable()
            .aspectRatio(contentMode: .fill)
            .frame(width: 200, height: 200)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .shadow(radius: 4)
            .overlay(alignment: .topTrailing) {
                deleteButton
            }
            .overlay(alignment: .bottomTrailing) {
                editButton
            }
    }
    
    @ViewBuilder
    private var iconCoverView: some View {
        RoundedRectangle(cornerRadius: 16)
            .fill(.gray.opacity(0.1))
            .frame(width: 200, height: 200)
            .overlay {
                Image(systemName: symbolName)
                    .font(.system(size: 80))
                    .foregroundStyle(.indigo)
            }
            .shadow(radius: 4)
            .overlay(alignment: .bottomTrailing) {
                addPhotoButton
            }
    }
    
    @ViewBuilder
    private var deleteButton: some View {
        Button(role: .destructive) {
            withAnimation {
                coverImageData = nil
                selectedPhoto = nil
                useCustomCover = false
            }
        } label: {
            Image(systemName: "trash")
                .font(.title3)
                .foregroundStyle(.white)
                .padding(8)
                .background(.red, in: Circle())
        }
        .padding(8)
    }
    
    @ViewBuilder
    private var editButton: some View {
        PhotosPicker(selection: $selectedPhoto, matching: .images) {
            Image(systemName: "pencil")
                .font(.title3)
                .foregroundStyle(.white)
                .padding(8)
                .background(.blue, in: Circle())
        }
        .padding(8)
    }
    
    @ViewBuilder
    private var addPhotoButton: some View {
        PhotosPicker(selection: $selectedPhoto, matching: .images) {
            Image(systemName: "photo")
                .font(.title3)
                .foregroundStyle(.white)
                .padding(8)
                .background(.blue, in: Circle())
        }
        .padding(8)
    }
    
    // MARK: - Methods
    
    private func saveChanges() {
        list.name = name
        list.symbolName = symbolName
        list.coverImageData = useCustomCover ? coverImageData : nil
    }
    
    private func deleteBooks(at offsets: IndexSet) {
        if var books = list.books {
            books.remove(atOffsets: offsets)
            list.books = books
        }
    }
}
