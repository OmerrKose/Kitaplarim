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
            status: status
        )
    }
}
