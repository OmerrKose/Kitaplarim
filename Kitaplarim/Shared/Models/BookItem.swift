//
//  BookItem.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 16.02.2026.
//

import Foundation

/// Unified model for book data from any API source.
/// Used for search results and previews before being saved as a `Book`.
struct BookItem: Identifiable, Hashable, Sendable, Codable {
    let id: String
    let title: String
    let authors: [String]
    let description: String?
    let publisher: String?
    let publishedDate: String?
    let pageCount: Int?
    let genre: String?
    let thumbnailURL: URL?
    let isbn13: String?
    let originalTitle: String?
    let translators: [String]?
    let series: String?
    let seriesNumber: String?
    let categories: [String]?
    let language: String?
    let languageName: String?
    let editionCount: Int?

    enum CodingKeys: String, CodingKey {
        case id, title, authors, description, publisher, publishedDate
        case pageCount, genre, isbn13, originalTitle, translators
        case series, seriesNumber, categories, language, languageName
        case thumbnailURL = "thumbnailURL"
        case coverUrl = "coverUrl"
        case editionCount = "editionCount"
        case editionCountSnake = "edition_count"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        authors = try container.decode([String].self, forKey: .authors)
        description = try container.decodeIfPresent(String.self, forKey: .description)
        publisher = try container.decodeIfPresent(String.self, forKey: .publisher)
        publishedDate = try container.decodeIfPresent(String.self, forKey: .publishedDate)
        pageCount = try container.decodeIfPresent(Int.self, forKey: .pageCount)
        genre = try container.decodeIfPresent(String.self, forKey: .genre)
        isbn13 = try container.decodeIfPresent(String.self, forKey: .isbn13)
        originalTitle = try container.decodeIfPresent(String.self, forKey: .originalTitle)
        translators = try container.decodeIfPresent([String].self, forKey: .translators)
        series = try container.decodeIfPresent(String.self, forKey: .series)
        seriesNumber = try container.decodeIfPresent(String.self, forKey: .seriesNumber)
        categories = try container.decodeIfPresent([String].self, forKey: .categories)
        language = try container.decodeIfPresent(String.self, forKey: .language)
        languageName = try container.decodeIfPresent(String.self, forKey: .languageName)
        editionCount = try (container.decodeIfPresent(Int.self, forKey: .editionCount) ?? container.decodeIfPresent(Int.self, forKey: .editionCountSnake))
        if let urlString = try (container.decodeIfPresent(String.self, forKey: .coverUrl) ?? container.decodeIfPresent(String.self, forKey: .thumbnailURL)),
           let url = URL(string: urlString) {
            thumbnailURL = url
        } else {
            thumbnailURL = nil
        }
    }
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(title, forKey: .title)
        try container.encode(authors, forKey: .authors)
        try container.encodeIfPresent(description, forKey: .description)
        try container.encodeIfPresent(publisher, forKey: .publisher)
        try container.encodeIfPresent(publishedDate, forKey: .publishedDate)
        try container.encodeIfPresent(pageCount, forKey: .pageCount)
        try container.encodeIfPresent(genre, forKey: .genre)
        try container.encodeIfPresent(thumbnailURL?.absoluteString, forKey: .thumbnailURL)
        try container.encodeIfPresent(isbn13, forKey: .isbn13)
        try container.encodeIfPresent(originalTitle, forKey: .originalTitle)
        try container.encodeIfPresent(translators, forKey: .translators)
        try container.encodeIfPresent(series, forKey: .series)
        try container.encodeIfPresent(seriesNumber, forKey: .seriesNumber)
        try container.encodeIfPresent(categories, forKey: .categories)
        try container.encodeIfPresent(language, forKey: .language)
        try container.encodeIfPresent(languageName, forKey: .languageName)
        try container.encodeIfPresent(editionCount, forKey: .editionCount)
    }


    // Direct initializer for Google/OL API clients that construct BookItem manually
    init(
        id: String, title: String, authors: [String], description: String? = nil,
        publisher: String? = nil, publishedDate: String? = nil, pageCount: Int? = nil,
        genre: String? = nil, thumbnailURL: URL? = nil, isbn13: String? = nil,
        originalTitle: String? = nil, translators: [String]? = nil,
        series: String? = nil, seriesNumber: String? = nil,
        categories: [String]? = nil, language: String? = nil, languageName: String? = nil,
        editionCount: Int? = nil
    ) {
        self.id = id; self.title = title; self.authors = authors
        self.description = description; self.publisher = publisher
        self.publishedDate = publishedDate; self.pageCount = pageCount
        self.genre = genre; self.thumbnailURL = thumbnailURL; self.isbn13 = isbn13
        self.originalTitle = originalTitle; self.translators = translators
        self.series = series; self.seriesNumber = seriesNumber
        self.categories = categories; self.language = language; self.languageName = languageName
        self.editionCount = editionCount
    }
}

extension BookItem {
    /// Creates a new Book SwiftData model from this DTO.
    func toBook(status: ReadingStatus = .wantToRead) -> Book {
        Book(
            title: title,
            authors: authors,
            isbn: isbn13,
            pageCount: pageCount,
            publisher: publisher,
            publishedDate: publishedDate,
            descriptionText: description,
            thumbnailURL: thumbnailURL,
            genre: genre,
            categories: categories,
            translators: translators,
            series: series,
            seriesNumber: seriesNumber,
            languages: language != nil ? [language!] : nil,
            status: status
        )
    }
}
