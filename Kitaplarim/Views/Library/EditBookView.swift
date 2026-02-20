//
//  EditBookView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 19.02.2026.
//

import SwiftUI
import SwiftData
import PhotosUI

/// Sheet for editing an existing book's details — iOS Settings-style Form layout.
struct EditBookView: View {
    @Bindable var book: Book
    @Environment(\.dismiss) private var dismiss

    @State private var selectedPhoto: PhotosPickerItem?
    @State private var title: String = ""
    @State private var authorText: String = ""
    @State private var genre: String = ""
    @State private var publisher: String = ""
    @State private var totalPages: String = ""

    var body: some View {
        NavigationStack {
            Form {
                // MARK: Cover
                Section {
                    coverPreview
                        .frame(maxWidth: .infinity)
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                }

                // MARK: Info
                Section {
                    labeledField(icon: "text.cursor", label: "Title", text: $title, placeholder: "Book title")
                    labeledField(icon: "person", label: "Author(s)", text: $authorText, placeholder: "Comma-separated")
                    labeledField(icon: "tag", label: "Genre", text: $genre, placeholder: "Fiction, Science…")
                } header: {
                    Text("Book Info")
                }

                // MARK: Details
                Section {
                    labeledField(icon: "building.2", label: "Publisher", text: $publisher, placeholder: "Publisher name")
                    HStack(spacing: 12) {
                        Image(systemName: "doc.text")
                            .foregroundStyle(.indigo)
                            .frame(width: 22)
                        Text("Pages")
                            .foregroundStyle(.secondary)
                            .frame(width: 80, alignment: .leading)
                        TextField("0", text: $totalPages)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.leading)
                    }
                } header: {
                    Text("Details")
                }

                // MARK: Status
                Section {
                    Picker("Reading Status", selection: $book.status) {
                        ForEach(ReadingStatus.allCases) { status in
                            Text(status.rawValue).tag(status)
                        }
                    }
                    .pickerStyle(.segmented)
                    .listRowSeparator(.hidden)
                } header: {
                    Text("Reading Status")
                }
            }
            .navigationTitle("Edit Book")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveChanges()
                        dismiss()
                    }
                    .disabled(title.isEmpty)
                }
            }
            .onAppear {
                title = book.title
                authorText = book.authors.joined(separator: ", ")
                genre = book.genre ?? ""
                publisher = book.publisher ?? ""
                totalPages = book.pageCount.map { String($0) } ?? ""
            }
            .onChange(of: selectedPhoto) { _, newValue in
                Task {
                    if let data = try? await newValue?.loadTransferable(type: Data.self),
                       let uiImage = UIImage(data: data),
                       let compressed = uiImage.jpegData(compressionQuality: 0.7) {
                        await MainActor.run { book.coverImageData = compressed }
                    }
                }
            }
        }
    }

    // MARK: - Cover Preview

    @ViewBuilder
    private var coverPreview: some View {
        VStack(spacing: 12) {
            // Cover display
            Group {
                if let data = book.coverImageData, let uiImage = UIImage(data: data) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(height: 200)
                        .cornerRadius(12)
                        .shadow(radius: 4)
                } else if let url = book.thumbnailURL {
                    AsyncImage(url: url) { img in
                        img.resizable().aspectRatio(contentMode: .fit)
                            .frame(height: 200).cornerRadius(12)
                    } placeholder: {
                        coverPlaceholder
                    }
                } else {
                    coverPlaceholder
                }
            }

            // Action buttons
            HStack(spacing: 14) {
                PhotosPicker(selection: $selectedPhoto, matching: .images) {
                    Label(book.coverImageData == nil ? "Add Cover Photo" : "Change Photo",
                          systemImage: "photo.on.rectangle.angled")
                }
                .buttonStyle(.bordered)

                if book.coverImageData != nil {
                    Button(role: .destructive) {
                        book.coverImageData = nil
                    } label: {
                        Label("Remove", systemImage: "trash")
                    }
                    .buttonStyle(.bordered)
                }
            }
            .padding(.bottom, 8)
        }
        .padding(.top, 8)
    }

    private var coverPlaceholder: some View {
        RoundedRectangle(cornerRadius: 12)
            .foregroundStyle(Color(uiColor: .secondarySystemBackground))
            .frame(height: 120)
            .overlay(Image(systemName: "book.closed").font(.largeTitle).foregroundStyle(.secondary))
    }

    // MARK: - Labeled Field

    private func labeledField(icon: String, label: String, text: Binding<String>, placeholder: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(.indigo)
                .frame(width: 22)
            Text(label)
                .foregroundStyle(.secondary)
                .frame(width: 80, alignment: .leading)
            TextField(placeholder, text: text)
        }
    }

    // MARK: - Save

    private func saveChanges() {
        book.title = title
        book.authors = authorText.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        if book.authors.isEmpty { book.authors = [authorText] }
        book.genre = genre.isEmpty ? nil : genre
        book.publisher = publisher.isEmpty ? nil : publisher
        book.pageCount = Int(totalPages)
    }
}
