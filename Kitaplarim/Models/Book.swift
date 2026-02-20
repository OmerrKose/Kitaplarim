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
    var genre: String?
    var addedDate: Date
    var finishedDate: Date?    // set automatically when status → .read
    var rating: Int?           // 1–5 stars
    var personalNotes: String?
    var currentPage: Int?      // for reading progress

    // Status
    var status: ReadingStatus

    // Relationships
    var lists: [LibraryList]?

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
        status: ReadingStatus = .wantToRead,
        addedDate: Date = Date(),
        finishedDate: Date? = nil,
        rating: Int? = nil,
        personalNotes: String? = nil,
        currentPage: Int? = nil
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
        self.status = status
        self.addedDate = addedDate
        self.finishedDate = finishedDate
        self.rating = rating
        self.personalNotes = personalNotes
        self.currentPage = currentPage
    }
}

enum ReadingStatus: String, Codable, CaseIterable, Identifiable {
    case wantToRead = "Want to Read"
    case reading = "Reading"
    case read = "Read"

    var id: String { rawValue }
}
