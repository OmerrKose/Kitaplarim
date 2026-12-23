//
//  BookFormViewModel.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 09.11.2026.
//

import SwiftUI
import SwiftData
import PhotosUI
import Observation

@Observable
@MainActor
final class BookFormViewModel {

    // MARK: - Mode

    enum Mode {
        case add
        case edit(Book)
    }

    let mode: Mode

    // MARK: - Form State

    var status: ReadingStatus = .wantToRead
    var title: String = ""
    var authors: [String] = []
    var translators: [String] = []
    var categories: [String] = []
    var tags: [String] = []
    var series: String = ""
    var seriesNumber: String = ""
    var languages: [String] = []

    var publishers: [String] = []
    var publicationPlace: String = ""
    var totalPages: String = ""
    var isbn: String = ""

    var publishedDate: Date? = nil
    var originalPublishedDate: Date? = nil

    var purchaseDate: Date? = nil
    var purchasePrice: String = ""
    var purchaseCurrency: String = ""

    /// Whether the progressive-disclosure "additional info" section is open.
    var isAdditionalInfoExpanded: Bool = false

    // MARK: - Photo State

    var selectedPhoto: PhotosPickerItem? = nil
    var coverImageData: Data? = nil

    // MARK: - Suggestions

    /// Autocomplete sources collected from existing books in the library.
    var allAuthors: [String] = []
    var allTranslators: [String] = []
    var allCategories: [String] = []
    var allTags: [String] = []
    var allPublishers: [String] = []
    var allLanguages: [String] = []

    // MARK: - Initializers

    init() {
        self.mode = .add
    }

    init(book: Book) {
        self.mode = .edit(book)
    }

    // MARK: - Computed Properties

    /// Remote cover URL of the edited book, used when no local cover data exists.
    var initialThumbnailURL: URL? {
        if case .edit(let book) = mode { return book.thumbnailURL }
        return nil
    }

    var navTitle: LocalizedStringKey {
        switch mode {
        case .add:  return "Kitap Ekle"
        case .edit: return "Kitabı Düzenle"
        }
    }

    /// True when the title is non-empty.
    var canSave: Bool {
        !title.trimmingCharacters(in: .whitespaces).isEmpty
    }

    /// True when any field in the additional info section has a value.
    var hasAdditionalInfoValues: Bool {
        !series.trimmingCharacters(in: .whitespaces).isEmpty ||
        !seriesNumber.trimmingCharacters(in: .whitespaces).isEmpty ||
        !translators.isEmpty ||
        !languages.isEmpty ||
        !tags.isEmpty ||
        !publicationPlace.trimmingCharacters(in: .whitespaces).isEmpty ||
        originalPublishedDate != nil ||
        purchaseDate != nil ||
        !purchasePrice.trimmingCharacters(in: .whitespaces).isEmpty ||
        !purchaseCurrency.trimmingCharacters(in: .whitespaces).isEmpty
    }

    // MARK: - Suggestions Loader

    /// Fetches all books and collects unique authors, translators, categories, tags, publishers and languages for autocomplete.
    func loadSuggestions(in modelContext: ModelContext) async {
        var descriptor = FetchDescriptor<Book>()
        descriptor.propertiesToFetch = [
            \.authors,
            \.translators,
            \.categories,
            \.genre,
            \.tags,
            \.publisher,
            \.languages
        ]
        guard let books = try? modelContext.fetch(descriptor) else { return }

        var authorsSet = Set<String>()
        var translatorsSet = Set<String>()
        var categoriesSet = Set<String>()
        var tagsSet = Set<String>()
        var publishersSet = Set<String>()
        var languagesSet = Set<String>()

        for book in books {
            authorsSet.formUnion(book.authors)
            if let translators = book.translators { translatorsSet.formUnion(translators) }
            if let cats = book.categories { categoriesSet.formUnion(cats) }
            if let genre = book.genre, !genre.isEmpty { categoriesSet.insert(genre) }
            if let tags = book.tags { tagsSet.formUnion(tags) }
            if let pub = book.publisher, !pub.isEmpty { publishersSet.insert(pub) }
            if let langs = book.languages { languagesSet.formUnion(langs) }
        }

        allAuthors = authorsSet.sorted()
        allTranslators = translatorsSet.sorted()
        allCategories = categoriesSet.sorted()
        allTags = tagsSet.sorted()
        allPublishers = publishersSet.sorted()
        allLanguages = languagesSet.sorted()
    }

    // MARK: - Photo Selection Handler

    /// Loads the picked photo, validates it as a cover and stores it JPEG-compressed.
    func handlePhotoSelection(_ item: PhotosPickerItem?) async {
        guard let item else { return }
        if let data = try? await item.loadTransferable(type: Data.self),
           let uiImage = UIImage(data: data),
           uiImage.isValidCoverImage,
           let compressed = uiImage.jpegData(compressionQuality: 0.7) {
            self.coverImageData = compressed
        }
    }

    // MARK: - Populate (edit mode only)

    /// Fills the form fields from the edited book; no-op in add mode.
    func populateIfEditing() {
        guard case .edit(let book) = mode else { return }

        if let data = book.coverImageData, let uiImage = UIImage(data: data), uiImage.isValidCoverImage {
            coverImageData = data
        } else {
            coverImageData = nil
        }
        status         = book.status
        title          = book.title
        authors        = book.authors

        var cats = book.categories ?? []
        if let g = book.genre, !cats.contains(g) { cats.append(g) }
        categories  = cats
        tags        = book.tags ?? []
        translators = book.translators ?? []
        series      = book.series ?? ""
        seriesNumber = book.seriesNumber ?? ""
        languages   = book.languages ?? []

        if let pub = book.publisher, !pub.isEmpty { publishers = [pub] }
        publicationPlace = book.publicationPlace ?? ""
        totalPages       = book.pageCount.map { String($0) } ?? ""
        isbn             = book.isbn ?? ""

        // Parse existing String dates (yyyy-MM-dd or plain year) → Date?
        if let str = book.publishedDate, !str.isEmpty {
            publishedDate = AppDateFormatters.parseDateString(str)
        }
        if let str = book.originalPublishedDate, !str.isEmpty {
            originalPublishedDate = AppDateFormatters.parseDateString(str)
        }

        if let pDate = book.purchaseDate {
            purchaseDate     = pDate
            purchasePrice    = book.purchasePrice.map { String(format: "%.2f", $0) } ?? ""
            purchaseCurrency = book.purchaseCurrency ?? ""
        } else {
            if let price = book.purchasePrice {
                purchasePrice = String(format: "%.2f", price)
            }
            purchaseCurrency = book.purchaseCurrency ?? ""
        }

        // Auto-expand additional info if any field has content
        if hasAdditionalInfoValues {
            isAdditionalInfoExpanded = true
        }
    }

    // MARK: - Save

    /// Inserts a new book or writes form values back to the edited book.
    func save(in modelContext: ModelContext) {
        let cleanTitle    = title.trimmingCharacters(in: .whitespaces)
        let publisherVal  = publishers.first.flatMap { $0.isEmpty ? nil : $0 }
        let pubDateStr    = publishedDate.map { AppDateFormatters.isoDate.string(from: $0) }
        let origDateStr   = originalPublishedDate.map { AppDateFormatters.isoDate.string(from: $0) }
        let cleanPrice    = purchasePrice.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        let priceVal      = Double(cleanPrice)
        let cleanCurrency = purchaseCurrency.trimmingCharacters(in: .whitespaces)
        let hasPurchase   = purchaseDate != nil || priceVal != nil || !cleanCurrency.isEmpty

        switch mode {

        case .add:
            let newBook = Book(
                title:                 cleanTitle,
                authors:               authors.isEmpty ? [] : authors,
                pageCount:             Int(totalPages),
                publisher:             publisherVal,
                publishedDate:         pubDateStr,
                genre:                 categories.first,
                categories:            categories.isEmpty    ? nil : categories,
                tags:                  tags.isEmpty         ? nil : tags,
                translators:           translators.isEmpty  ? nil : translators,
                series:                series.isEmpty       ? nil : series,
                seriesNumber:          seriesNumber.isEmpty ? nil : seriesNumber,
                languages:             languages.isEmpty    ? nil : languages,
                publicationPlace:      publicationPlace.isEmpty ? nil : publicationPlace,
                originalPublishedDate: origDateStr,
                purchaseDate:          hasPurchase ? purchaseDate : nil,
                purchasePrice:         priceVal,
                purchaseCurrency:      (hasPurchase && !cleanCurrency.isEmpty) ? cleanCurrency : nil,
                status:                status
            )
            newBook.coverImageData = coverImageData
            if coverImageData != nil {
                newBook.coverUpdatedAt = Date()
            }
            newBook.isbn           = isbn.isEmpty ? nil : isbn
            modelContext.insert(newBook)

        case .edit(let book):
            if book.coverImageData != coverImageData {
                book.coverImageData = coverImageData
                book.coverUpdatedAt = coverImageData != nil ? Date() : nil
            }
            book.status              = status
            book.title               = cleanTitle
            book.authors             = authors.isEmpty ? ["Bilinmiyor"] : authors
            book.categories          = categories.isEmpty ? nil : categories
            book.genre               = categories.first
            book.tags                = tags.isEmpty        ? nil : tags
            book.translators         = translators.isEmpty ? nil : translators
            book.series              = series.isEmpty      ? nil : series
            book.seriesNumber        = seriesNumber.isEmpty ? nil : seriesNumber
            book.languages           = languages.isEmpty   ? nil : languages
            book.publisher           = publisherVal
            book.publicationPlace    = publicationPlace.isEmpty ? nil : publicationPlace
            book.publishedDate         = pubDateStr
            book.originalPublishedDate = origDateStr
            book.pageCount           = Int(totalPages)
            book.isbn                = isbn.isEmpty ? nil : isbn
            book.purchaseDate        = hasPurchase ? purchaseDate : nil
            book.purchasePrice       = priceVal
            book.purchaseCurrency    = (hasPurchase && !cleanCurrency.isEmpty) ? cleanCurrency : nil
            book.updatedAt           = Date()
        }
    }
}
