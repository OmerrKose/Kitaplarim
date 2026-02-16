//
//  AddBookManualView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import SwiftUI
import SwiftData

struct AddBookManualView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    
    @State private var title = ""
    @State private var author = ""
    @State private var genre = ""
    @State private var publisher = ""
    @State private var totalPages = ""
    @State private var status: ReadingStatus = .wantToRead
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Book Info") {
                    TextField("Title", text: $title)
                    TextField("Author", text: $author)
                    TextField("Genre", text: $genre)
                }
                
                Section("Details") {
                    TextField("Publisher", text: $publisher)
                    TextField("Total Pages", text: $totalPages)
                        .keyboardType(.numberPad)
                    
                    Picker("Status", selection: $status) {
                        ForEach(ReadingStatus.allCases) { status in
                            Text(status.rawValue).tag(status)
                        }
                    }
                }
            }
            .navigationTitle("Add Manually")
            .navigationBarTitleDisplayMode(.inline)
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
        }
    }
    
    private func saveBook() {
        let pageCount = Int(totalPages)
        let newBook = Book(
            title: title,
            authors: [author], // Simple single author for manual entry
            pageCount: pageCount,
            publisher: publisher.isEmpty ? nil : publisher,
            genre: genre.isEmpty ? nil : genre,
            status: status
        )
        
        modelContext.insert(newBook)
        dismiss()
    }
}

#Preview {
    AddBookManualView()
        .modelContainer(for: Book.self, inMemory: true)
}
