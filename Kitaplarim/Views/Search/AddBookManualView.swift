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

    // Basic info
    @State private var title = ""
    @State private var authors: [String] = []
    @State private var translators: [String] = []
    @State private var categories: [String] = []
    @State private var tags: [String] = []
    @State private var series = ""
    @State private var seriesNumber = ""
    @State private var publishers: [String] = []
    @State private var languages: [String] = []
    @State private var publicationPlace = ""
    @State private var publishedDate = ""
    @State private var originalPublishedDate = ""
    @State private var totalPages = ""
    @State private var isbn = ""
    @State private var status: ReadingStatus = .wantToRead

    // Purchase
    @State private var purchaseCurrency = ""
    @State private var purchasePriceText = ""
    @State private var purchaseDate: Date = Date()
    @State private var showPurchaseDate = false

    // Cover
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var coverImageData: Data?

    // Existing suggestions (pulled from all books)
    @Query private var allBooks: [Book]

    private var allAuthors: [String] {
        Array(Set(allBooks.flatMap { $0.authors })).sorted()
    }
    private var allTranslators: [String] {
        Array(Set(allBooks.compactMap { $0.translators }.flatMap { $0 })).sorted()
    }
    private var allCategories: [String] {
        Array(Set(allBooks.compactMap { $0.categories }.flatMap { $0 }
                  + allBooks.compactMap { $0.genre })).sorted()
    }
    private var allTags: [String] {
        Array(Set(allBooks.compactMap { $0.tags }.flatMap { $0 })).sorted()
    }
    private var allPublishers: [String] {
        Array(Set(allBooks.compactMap { $0.publisher })).sorted()
    }
    private var allLanguages: [String] {
        Array(Set(allBooks.compactMap { $0.languages }.flatMap { $0 })).sorted()
    }

    var body: some View {
        NavigationStack {
            List {
                coverSection
                statusSection
                infoSection
                classificationSection
                publicationSection
                purchaseSection
            }
            .listStyle(.insetGrouped)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Add Manually")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { saveBook() }
                        .disabled(title.isEmpty)
                }
            }
            .onChange(of: selectedPhoto) { _, newItem in
                Task {
                    if let data = try? await newItem?.loadTransferable(type: Data.self),
                       let uiImage = UIImage(data: data),
                       let compressed = uiImage.jpegData(compressionQuality: 0.7) {
                        await MainActor.run { coverImageData = compressed }
                    }
                }
            }
        }
    }

    // ─── Sections ────────────────────────────────────────────────

    private var coverSection: some View {
        Section {
            VStack(spacing: 12) {
                if let coverImageData, let uiImage = UIImage(data: coverImageData) {
                    Image(uiImage: uiImage)
                        .resizable().aspectRatio(contentMode: .fit)
                        .frame(height: 200).cornerRadius(12).shadow(radius: 4)
                } else {
                    RoundedRectangle(cornerRadius: 12)
                        .foregroundStyle(Color(uiColor: .secondarySystemBackground))
                        .frame(height: 160)
                        .overlay {
                            VStack(spacing: 8) {
                                Image(systemName: "book.closed").font(.system(size: 44)).foregroundStyle(.secondary)
                                Text("No Cover").font(.caption).foregroundStyle(.tertiary)
                            }
                        }
                        .padding(.horizontal, 40)
                }
                HStack(spacing: 16) {
                    PhotosPicker(selection: $selectedPhoto, matching: .images) {
                        Label(coverImageData == nil ? "Add Cover" : "Change Cover",
                              systemImage: "photo.on.rectangle.angled")
                    }
                    .buttonStyle(.bordered)
                    if coverImageData != nil {
                        Button(role: .destructive) {
                            withAnimation { self.coverImageData = nil; selectedPhoto = nil }
                        } label: { Label("Remove", systemImage: "trash") }
                        .buttonStyle(.bordered)
                    }
                }
            }
            .frame(maxWidth: .infinity).padding(.vertical, 8).listRowSeparator(.hidden)
        }
    }

    private var statusSection: some View {
        Section(LocalizedStringKey("Reading Status")) {
            Picker("Status", selection: $status) {
                ForEach(ReadingStatus.allCases) { s in
                    Text(LocalizedStringKey(s.rawValue)).tag(s)
                }
            }
            .pickerStyle(.segmented)
            .listRowSeparator(.hidden)
        }
    }

    private var infoSection: some View {
        Section(LocalizedStringKey("Book Info")) {
            labeledField(icon: "text.cursor", label: "Title", text: $title, placeholder: "Book title")
            TokenInputField(
                title: String(localized: "Author"),
                placeholder: "Ad Soyad...",
                tokens: $authors,
                suggestions: allAuthors,
                icon: "person.fill"
            )
            TokenInputField(
                title: String(localized: "Translators"),
                placeholder: "Çevirmen ekle...",
                tokens: $translators,
                suggestions: allTranslators,
                icon: "person.2"
            )
        }
    }

    private var classificationSection: some View {
        Section(LocalizedStringKey("Classification")) {
            TokenInputField(
                title: String(localized: "Categories"),
                placeholder: "Kategori ekle...",
                tokens: $categories,
                suggestions: allCategories,
                icon: "folder"
            )
            TokenInputField(
                title: String(localized: "Tags"),
                placeholder: "Etiket ekle...",
                tokens: $tags,
                suggestions: allTags,
                icon: "tag"
            )
            labeledField(icon: "books.vertical", label: "Series", text: $series, placeholder: "Seri adı...")
            labeledField(icon: "number", label: "Series No", text: $seriesNumber, placeholder: "Seri numarası...")
                .keyboardType(.numberPad)
        }
    }

    private var publicationSection: some View {
        Section(LocalizedStringKey("Publication")) {
            TokenInputField(
                title: String(localized: "Publisher"),
                placeholder: "Yayınevi ekle...",
                tokens: $publishers,
                suggestions: allPublishers,
                icon: "building.2"
            )
            TokenInputField(
                title: String(localized: "Languages"),
                placeholder: "Dil ekle...",
                tokens: $languages,
                suggestions: allLanguages,
                icon: "globe"
            )
            labeledField(icon: "mappin.and.ellipse", label: "Pub. Place", text: $publicationPlace, placeholder: "Şehir, Ülke...")
            labeledField(icon: "calendar", label: "Published", text: $publishedDate, placeholder: "YYYY-AA-GG")
            labeledField(icon: "clock.arrow.circlepath", label: "Orig. Pub.", text: $originalPublishedDate, placeholder: "Orijinal yayın tarihi")
            HStack(spacing: 12) {
                Image(systemName: "doc.text").foregroundStyle(.indigo).frame(width: 22)
                Text(LocalizedStringKey("Pages")).foregroundStyle(.primary)
                Spacer(minLength: 8)
                TextField("0", text: $totalPages)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.trailing)
                    .foregroundStyle(.secondary)
                    .toolbar {
                        ToolbarItemGroup(placement: .keyboard) {
                            Spacer()
                            Button("Bitti") {
                                UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                            }
                            .fontWeight(.semibold)
                        }
                    }
            }
            labeledField(icon: "barcode", label: "ISBN", text: $isbn, placeholder: "ISBN")
        }
    }

    private var purchaseSection: some View {
        Section(LocalizedStringKey("Purchase History")) {
            HStack(spacing: 12) {
                Image(systemName: "dollarsign.circle").foregroundStyle(.indigo).frame(width: 22)
                Text(LocalizedStringKey("Currency")).foregroundStyle(.primary)
                Spacer(minLength: 8)
                TextField("USD, TRY...", text: $purchaseCurrency)
                    .multilineTextAlignment(.trailing)
                    .foregroundStyle(.secondary)
            }
            HStack(spacing: 12) {
                Image(systemName: "banknote").foregroundStyle(.indigo).frame(width: 22)
                Text(LocalizedStringKey("Price")).foregroundStyle(.primary)
                Spacer(minLength: 8)
                TextField("0.00", text: $purchasePriceText)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .foregroundStyle(.secondary)
                    .toolbar {
                        ToolbarItemGroup(placement: .keyboard) {
                            Spacer()
                            Button("Bitti") {
                                UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                            }
                            .fontWeight(.semibold)
                        }
                    }
            }
            Toggle(LocalizedStringKey("Date"), isOn: $showPurchaseDate)
            if showPurchaseDate {
                DatePicker(
                    LocalizedStringKey("Date"),
                    selection: $purchaseDate,
                    displayedComponents: [.date]
                )
                .datePickerStyle(.compact)
                .labelsHidden()
            }
        }
    }

    // MARK: - Labeled Field helper
    private func labeledField(icon: String, label: String, text: Binding<String>, placeholder: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).foregroundStyle(.indigo).frame(width: 22)
            Text(LocalizedStringKey(label)).foregroundStyle(.primary)
            Spacer(minLength: 8)
            TextField(LocalizedStringKey(placeholder), text: text)
                .multilineTextAlignment(.trailing)
                .foregroundStyle(.secondary)
                .textInputAutocapitalization(.never)
        }
    }

    private func saveBook() {
        let pageCount = Int(totalPages)
        let price = Double(purchasePriceText.replacingOccurrences(of: ",", with: "."))
        let newBook = Book(
            title: title,
            authors: authors.isEmpty ? [] : authors,
            pageCount: pageCount,
            publisher: publishers.first,
            genre: categories.first,
            status: status
        )
        newBook.coverImageData = coverImageData
        newBook.translators = translators.isEmpty ? nil : translators
        newBook.categories = categories.isEmpty ? nil : categories
        newBook.tags = tags.isEmpty ? nil : tags
        newBook.series = series.isEmpty ? nil : series
        newBook.seriesNumber = seriesNumber.isEmpty ? nil : seriesNumber
        newBook.languages = languages.isEmpty ? nil : languages
        newBook.publicationPlace = publicationPlace.isEmpty ? nil : publicationPlace
        newBook.publishedDate = publishedDate.isEmpty ? nil : publishedDate
        newBook.originalPublishedDate = originalPublishedDate.isEmpty ? nil : originalPublishedDate
        newBook.isbn = isbn.isEmpty ? nil : isbn
        if !purchaseCurrency.isEmpty { newBook.purchaseCurrency = purchaseCurrency }
        if let p = price { newBook.purchasePrice = p }
        if showPurchaseDate { newBook.purchaseDate = purchaseDate }
        modelContext.insert(newBook)
        dismiss()
    }
}

#Preview {
    AddBookManualView()
        .modelContainer(for: Book.self, inMemory: true)
}
