//
//  BookItem.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 16.02.2026.
//

import Foundation

/// Unified model for book data from any API source.
/// Used for search results and previews before being saved as a `Book`.
struct BookItem: Identifiable {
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
