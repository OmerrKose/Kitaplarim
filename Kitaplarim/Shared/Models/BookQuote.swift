//
//  BookQuote.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.02.2026.
//

import Foundation

nonisolated struct BookQuote: Codable, Identifiable, Hashable, Sendable {
    var id: UUID
    var text: String
    var pageNumber: Int?
    var dateAdded: Date
    var note: String?

    nonisolated init(
        id: UUID = UUID(),
        text: String,
        pageNumber: Int? = nil,
        dateAdded: Date = Date(),
        note: String? = nil
    ) {
        self.id = id
        self.text = text
        self.pageNumber = pageNumber
        self.dateAdded = dateAdded
        self.note = note
    }
}
