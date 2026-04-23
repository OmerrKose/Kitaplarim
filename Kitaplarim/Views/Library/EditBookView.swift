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

    @Query private var allBooks: [Book]

    // MARK: - State: Images & Essential
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var title: String = ""
    @State private var authors: [String] = []

    // MARK: - State: Classification
    @State private var categories: [String] = []
    @State private var tags: [String] = []

    // MARK: - State: Detailed Info
    @State private var translators: [String] = []
    @State private var series: String = ""
    @State private var seriesNumber: String = ""
    @State private var languages: [String] = []

    // MARK: - State: Publication Info
    @State private var publisher: String = ""
    @State private var publicationPlace: String = ""
    @State private var totalPages: String = ""
    @State private var isbn: String = ""

    // Date pickers
    @State private var publishedDateValue: Date = Date()
    @State private var hasPublishedDate: Bool = false
    @State private var originalPublishedDateValue: Date = Date()
    @State private var hasOriginalPublishedDate: Bool = false

    // MARK: - State: Purchase Info
    @State private var hasPurchaseDate: Bool = false
    @State private var purchaseDate: Date = Date()
    @State private var purchasePrice: String = ""
    @State private var purchaseCurrency: String = ""

    // Shared date formatter
    private let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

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

                // MARK: Status
                Section {
                    Picker(LocalizedStringKey("Reading Status"), selection: $book.status) {
                        ForEach(ReadingStatus.allCases) { status in
                            Text(LocalizedStringKey(status.rawValue)).tag(status)
                        }
                    }
                    .pickerStyle(.segmented)
                    .listRowSeparator(.hidden)
                } header: {
                    Text(LocalizedStringKey("Reading Status"))
                }

                // MARK: Info
                Section {
                    labeledField(icon: "text.cursor", label: "Title", text: $title, placeholder: "Book title")
                        .textInputAutocapitalization(.words)
                    TokenInputField(title: "Author(s)", placeholder: "Add author...", tokens: $authors, suggestions: allAuthors, icon: "person.fill")
                } header: {
                    Text(LocalizedStringKey("Book Info"))
                }

                // MARK: Classification (Tags/Genres)
                Section {
                    TokenInputField(title: "Categories", placeholder: "Add category...", tokens: $categories, suggestions: allCategories, icon: "folder")
                    TokenInputField(title: "Tags", placeholder: "Add tag...", tokens: $tags, suggestions: allTags, icon: "tag")
                } header: {
                    Text(LocalizedStringKey("Classification"))
                }

                // MARK: Details & Series
                Section {
                    TokenInputField(title: "Translators", placeholder: "Add translator...", tokens: $translators, suggestions: allTranslators, icon: "person.2")
                    TokenInputField(title: "Languages", placeholder: "Add language...", tokens: $languages, suggestions: allLanguages, icon: "globe")

                    labeledField(icon: "books.vertical", label: "Series", text: $series, placeholder: "Series name")
                    if !series.isEmpty {
                        labeledField(icon: "number", label: "Number", text: $seriesNumber, placeholder: "Volume or number")
                    }
                } header: {
                    Text(LocalizedStringKey("Details"))
                }

                // MARK: Publication
                Section {
                    labeledField(icon: "building.2", label: "Publisher", text: $publisher, placeholder: "Publisher name")
                    labeledField(icon: "mappin.and.ellipse", label: "Pub. Place", text: $publicationPlace, placeholder: "City, Country")

                    // Published Date – DatePicker
                    VStack(alignment: .leading, spacing: 6) {
                        Toggle(isOn: $hasPublishedDate) {
                            HStack(spacing: 12) {
                                Image(systemName: "calendar").foregroundStyle(.indigo).frame(width: 22)
                                Text(LocalizedStringKey("Published"))
                            }
                        }
                        .tint(.indigo)
                        if hasPublishedDate {
                            DatePicker("", selection: $publishedDateValue, displayedComponents: .date)
                                .datePickerStyle(.graphical)
                                .labelsHidden()
                        }
                    }

                    // Original Published Date – DatePicker
                    VStack(alignment: .leading, spacing: 6) {
                        Toggle(isOn: $hasOriginalPublishedDate) {
                            HStack(spacing: 12) {
                                Image(systemName: "clock.arrow.circlepath").foregroundStyle(.indigo).frame(width: 22)
                                Text(LocalizedStringKey("Orig. Pub."))
                            }
                        }
                        .tint(.indigo)
                        if hasOriginalPublishedDate {
                            DatePicker("", selection: $originalPublishedDateValue, displayedComponents: .date)
                                .datePickerStyle(.graphical)
                                .labelsHidden()
                        }
                    }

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

                    labeledField(icon: "barcode", label: "ISBN", text: $isbn, placeholder: "ISBN-10 or 13")
                } header: {
                    Text(LocalizedStringKey("Publication"))
                }

                // MARK: Purchase History
                Section {
                    Toggle(LocalizedStringKey("Add Purchase Info"), isOn: $hasPurchaseDate)
                        .tint(.indigo)

                    if hasPurchaseDate {
                        DatePicker(LocalizedStringKey("Date"), selection: $purchaseDate, displayedComponents: .date)

                        HStack(spacing: 12) {
                            Image(systemName: "banknote").foregroundStyle(.indigo).frame(width: 22)
                            Text(LocalizedStringKey("Price")).foregroundStyle(.primary)
                            Spacer(minLength: 8)
                            HStack {
                                TextField("0.00", text: $purchasePrice)
                                    .keyboardType(.decimalPad)
                                    .multilineTextAlignment(.trailing)
                                    .toolbar {
                                        ToolbarItemGroup(placement: .keyboard) {
                                            Spacer()
                                            Button("Bitti") {
                                                UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                                            }
                                            .fontWeight(.semibold)
                                        }
                                    }
                                Divider()
                                TextField("USD, TRY...", text: $purchaseCurrency)
                                    .frame(width: 80)
                                    .multilineTextAlignment(.trailing)
                            }
                            .foregroundStyle(.secondary)
                        }
                    }
                } header: {
                    Text(LocalizedStringKey("Purchase History"))
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(LocalizedStringKey("Edit Book"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(LocalizedStringKey("Cancel")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(LocalizedStringKey("Save")) {
                        saveChanges()
                        dismiss()
                    }
                    .disabled(title.isEmpty)
                }
            }
            .onAppear(perform: populateData)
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

    // MARK: - Computed Suggestions
    private var allAuthors: [String] { Array(Set(allBooks.flatMap { $0.authors })).sorted() }
    private var allCategories: [String] { Array(Set(allBooks.compactMap { $0.categories }.flatMap { $0 } + allBooks.compactMap { $0.genre })).sorted() }
    private var allTags: [String] { Array(Set(allBooks.compactMap { $0.tags }.flatMap { $0 })).sorted() }
    private var allTranslators: [String] { Array(Set(allBooks.compactMap { $0.translators }.flatMap { $0 })).sorted() }
    private var allLanguages: [String] { Array(Set(allBooks.compactMap { $0.languages }.flatMap { $0 })).sorted() }

    // MARK: - Populate Data
    private func populateData() {
        title = book.title
        authors = book.authors

        // Combine legacy genre and categories
        var cats = book.categories ?? []
        if let g = book.genre, !cats.contains(g) { cats.append(g) }
        categories = cats
        tags = book.tags ?? []
        translators = book.translators ?? []
        series = book.series ?? ""
        seriesNumber = book.seriesNumber ?? ""
        languages = book.languages ?? []

        publisher = book.publisher ?? ""
        publicationPlace = book.publicationPlace ?? ""

        // Parse existing string dates
        if let pDateStr = book.publishedDate, let date = dateFormatter.date(from: pDateStr) {
            hasPublishedDate = true
            publishedDateValue = date
        } else if let pDateStr = book.publishedDate, !pDateStr.isEmpty,
                  let yearDate = Calendar.current.date(from: DateComponents(year: Int(pDateStr))) {
            hasPublishedDate = true
            publishedDateValue = yearDate
        }

        if let oDateStr = book.originalPublishedDate, let date = dateFormatter.date(from: oDateStr) {
            hasOriginalPublishedDate = true
            originalPublishedDateValue = date
        } else if let oDateStr = book.originalPublishedDate, !oDateStr.isEmpty,
                  let yearDate = Calendar.current.date(from: DateComponents(year: Int(oDateStr))) {
            hasOriginalPublishedDate = true
            originalPublishedDateValue = yearDate
        }

        totalPages = book.pageCount.map { String($0) } ?? ""
        isbn = book.isbn ?? ""

        if let pDate = book.purchaseDate {
            hasPurchaseDate = true
            purchaseDate = pDate
            purchasePrice = book.purchasePrice.map { String(format: "%.2f", $0) } ?? ""
            purchaseCurrency = book.purchaseCurrency ?? ""
        }
    }

    // MARK: - Cover Preview
    @ViewBuilder
    private var coverPreview: some View {
        VStack(spacing: 12) {
            Group {
                if let data = book.coverImageData, let uiImage = UIImage(data: data) {
                    Image(uiImage: uiImage).resizable().aspectRatio(contentMode: .fit).frame(height: 200).cornerRadius(12).shadow(radius: 4)
                } else if let url = book.thumbnailURL {
                    AsyncImage(url: url) { img in
                        img.resizable().aspectRatio(contentMode: .fit).frame(height: 200).cornerRadius(12)
                    } placeholder: { coverPlaceholder }
                } else { coverPlaceholder }
            }
            HStack(spacing: 14) {
                PhotosPicker(selection: $selectedPhoto, matching: .images) {
                    Label(book.coverImageData == nil ? LocalizedStringKey("Add Cover Photo") : LocalizedStringKey("Change Photo"), systemImage: "photo.on.rectangle.angled")
                }.buttonStyle(.bordered)
                if book.coverImageData != nil {
                    Button(role: .destructive) { book.coverImageData = nil } label: { Label(LocalizedStringKey("Remove"), systemImage: "trash") }.buttonStyle(.bordered)
                }
            }.padding(.bottom, 8)
        }.padding(.top, 8)
    }

    private var coverPlaceholder: some View {
        RoundedRectangle(cornerRadius: 12).foregroundStyle(Color(uiColor: .secondarySystemBackground)).frame(height: 120)
            .overlay(Image(systemName: "book.closed").font(.largeTitle).foregroundStyle(.secondary))
    }

    // MARK: - Labeled Field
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

    // MARK: - Save
    private func saveChanges() {
        book.title = title
        book.authors = authors.isEmpty ? ["Unknown"] : authors

        book.categories = categories.isEmpty ? nil : categories
        book.genre = categories.first // Maintain backwards compat
        book.tags = tags.isEmpty ? nil : tags
        book.translators = translators.isEmpty ? nil : translators

        book.series = series.isEmpty ? nil : series
        book.seriesNumber = seriesNumber.isEmpty ? nil : seriesNumber
        book.languages = languages.isEmpty ? nil : languages

        book.publisher = publisher.isEmpty ? nil : publisher
        book.publicationPlace = publicationPlace.isEmpty ? nil : publicationPlace

        // Save dates as "yyyy-MM-dd" strings
        book.publishedDate = hasPublishedDate ? dateFormatter.string(from: publishedDateValue) : nil
        book.originalPublishedDate = hasOriginalPublishedDate ? dateFormatter.string(from: originalPublishedDateValue) : nil

        book.pageCount = Int(totalPages)
        book.isbn = isbn.isEmpty ? nil : isbn

        if hasPurchaseDate {
            book.purchaseDate = purchaseDate
            book.purchasePrice = Double(purchasePrice.replacingOccurrences(of: ",", with: "."))
            book.purchaseCurrency = purchaseCurrency.isEmpty ? nil : purchaseCurrency
        } else {
            book.purchaseDate = nil
            book.purchasePrice = nil
            book.purchaseCurrency = nil
        }
    }
}
