//
//  Book.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import Foundation
import SwiftData

@Model
final class Book {
    var id: UUID
    var title: String
    var authors: [String]
    var isbn: String?
    var pageCount: Int?
    var publisher: String?
    var publishedDate: String?
    var descriptionText: String?
    var thumbnailURL: URL?
    var coverImageData: Data?
    
    // Legacy genre field, keeping for migration/compatibility
    var genre: String?
    
    // New Categorization Fields
    var categories: [String]?
    var tags: [String]?
    
    // New Detailed Info
    var translators: [String]?
    var series: String?
    var seriesNumber: String? // String instead of Int to support e.g. "1.5"
    var languages: [String]?
    var publicationPlace: String?
    var originalPublishedDate: String?
    
    // Purchase Info
    var purchaseDate: Date?
    var purchasePrice: Double?
    var purchaseCurrency: String?
    var addedDate: Date
    var finishedDate: Date?    // set automatically when status → .read
    var rating: Int?           // 1–5 stars
    var personalNotes: String?
    var quotes: [BookQuote]?
    var currentPage: Int?      // for reading progress
    var manualSortOrder: Int?  // user-defined drag-and-drop order (nil = use addedDate)

    // Status
    var status: ReadingStatus

    // Relationships
    var lists: [LibraryList]?

    // Computed helpers for cleaner access
    var safeCategories: [String] { categories ?? [] }
    var safeTags: [String] { tags ?? [] }
    var safeTranslators: [String] { translators ?? [] }
    var safeLanguages: [String] { languages ?? [] }
    var safeAuthors: [String] { authors.isEmpty ? [] : authors } // authors is non-optional already
    var safeQuotes: [BookQuote] { quotes ?? [] }

    init(
        id: UUID = UUID(),
        title: String,
        authors: [String],
        isbn: String? = nil,
        pageCount: Int? = nil,
        publisher: String? = nil,
        publishedDate: String? = nil,
        descriptionText: String? = nil,
        thumbnailURL: URL? = nil,
        genre: String? = nil,
        categories: [String]? = nil,
        tags: [String]? = nil,
        translators: [String]? = nil,
        series: String? = nil,
        seriesNumber: String? = nil,
        languages: [String]? = nil,
        publicationPlace: String? = nil,
        originalPublishedDate: String? = nil,
        purchaseDate: Date? = nil,
        purchasePrice: Double? = nil,
        purchaseCurrency: String? = nil,
        status: ReadingStatus = .wantToRead,
        addedDate: Date = Date(),
        finishedDate: Date? = nil,
        rating: Int? = nil,
        personalNotes: String? = nil,
        quotes: [BookQuote]? = nil,
        currentPage: Int? = nil,
        manualSortOrder: Int? = nil
    ) {
        self.id = id
        self.title = title
        self.authors = authors
        self.isbn = isbn
        self.pageCount = pageCount
        self.publisher = publisher
        self.publishedDate = publishedDate
        self.descriptionText = descriptionText
        self.thumbnailURL = thumbnailURL
        self.genre = genre
        self.categories = categories
        self.tags = tags
        self.translators = translators
        self.series = series
        self.seriesNumber = seriesNumber
        self.languages = languages
        self.publicationPlace = publicationPlace
        self.originalPublishedDate = originalPublishedDate
        self.purchaseDate = purchaseDate
        self.purchasePrice = purchasePrice
        self.purchaseCurrency = purchaseCurrency
        self.status = status
        self.addedDate = addedDate
        self.finishedDate = finishedDate
        self.rating = rating
        self.personalNotes = personalNotes
        self.quotes = quotes
        self.currentPage = currentPage
        self.manualSortOrder = manualSortOrder
    }
}

enum ReadingStatus: String, Codable, CaseIterable, Identifiable {
    case wantToRead = "Want to Read"
    case reading = "Reading"
    case read = "Read"

    var id: String { rawValue }
}
