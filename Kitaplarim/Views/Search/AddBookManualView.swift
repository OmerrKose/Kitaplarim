//
//  AddBookManualView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import SwiftUI
import SwiftData
import PhotosUI

struct AddBookManualView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    
    @State private var title = ""
    @State private var author = ""
    @State private var genre = ""
    @State private var publisher = ""
    @State private var totalPages = ""
    @State private var status: ReadingStatus = .wantToRead
    
    // Cover Image
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var coverImageData: Data?
    
    var body: some View {
        NavigationStack {
            List {
                // Cover Image Section
                Section {
                    VStack(spacing: 12) {
                        if let coverImageData, let uiImage = UIImage(data: coverImageData) {
                            Image(uiImage: uiImage)
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(height: 200)
                                .cornerRadius(12)
                                .shadow(radius: 4)
                        } else {
                            // Placeholder when no cover selected
                            RoundedRectangle(cornerRadius: 12)
                                .foregroundStyle(Color(uiColor: .secondarySystemBackground))
                                .frame(height: 160)
                                .overlay(
                                    VStack(spacing: 8) {
                                        Image(systemName: "book.closed")
                                            .font(.system(size: 44))
                                            .foregroundStyle(.secondary)
                                        Text("No Cover")
                                            .font(.caption)
                                            .foregroundStyle(.tertiary)
                                    }
                                )
                                .padding(.horizontal, 40)
                        }

                        HStack(spacing: 16) {
                            PhotosPicker(selection: $selectedPhoto, matching: .images) {
                                Label(coverImageData == nil ? "Add Cover" : "Change Cover", systemImage: "photo.on.rectangle.angled")
                            }
                            .buttonStyle(.bordered)

                            if coverImageData != nil {
                                Button(role: .destructive) {
                                    withAnimation {
                                        self.coverImageData = nil
                                        selectedPhoto = nil
                                    }
                                } label: {
                                    Label("Remove", systemImage: "trash")
                                }
                                .buttonStyle(.bordered)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .listRowSeparator(.hidden)
                }
                
                // Book Info
                Section("Book Info") {
                    TextField("Title", text: $title)
                    TextField("Author", text: $author)
                    TextField("Genre", text: $genre)
                }
                
                // Details
                Section("Details") {
                    TextField("Publisher", text: $publisher)
                    TextField("Total Pages", text: $totalPages)
                        .keyboardType(.numberPad)
                }
                
                // Reading Status — Segmented Control
                Section("Reading Status") {
                    Picker("Status", selection: $status) {
                        ForEach(ReadingStatus.allCases) { status in
                            Text(status.rawValue).tag(status)
                        }
                    }
                    .pickerStyle(.segmented)
                    .listRowSeparator(.hidden)
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Add Manually")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                print("AddBookManualView opened")
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveBook()
                    }
                    .disabled(title.isEmpty || author.isEmpty)
                }
            }
            .onChange(of: selectedPhoto) { oldValue, newValue in
                Task {
                    if let data = try? await newValue?.loadTransferable(type: Data.self) {
                        // Compress image to reasonable size
                        if let uiImage = UIImage(data: data),
                           let compressed = uiImage.jpegData(compressionQuality: 0.7) {
                            await MainActor.run {
                                coverImageData = compressed
                            }
                        }
                    }
                }
            }
        }
    }
    
    private func saveBook() {
        let pageCount = Int(totalPages)
        let newBook = Book(
            title: title,
            authors: [author],
            pageCount: pageCount,
            publisher: publisher.isEmpty ? nil : publisher,
            genre: genre.isEmpty ? nil : genre,
            status: status
        )
        newBook.coverImageData = coverImageData
        
        modelContext.insert(newBook)
        dismiss()
    }
}

#Preview {
    AddBookManualView()
        .modelContainer(for: Book.self, inMemory: true)
}
