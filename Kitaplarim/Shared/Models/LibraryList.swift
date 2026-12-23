//
//  LibraryList.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import Foundation
import SwiftData

@Model
final class LibraryList {
    static let maxNameLength = 50

    var id: UUID
    var name: String
    var createdDate: Date
    var sortOrder: Int = 0

    var symbolName: String = "list.bullet.circle.fill"
    @Attribute(.externalStorage) var coverImageData: Data?
    var hexColor: String? = nil
    var bookOrder: [UUID] = []
    var updatedAt: Date = Date()
    var coverUpdatedAt: Date? = nil
    
    // Relationships
    @Relationship(inverse: \Book.lists)
    var books: [Book]?
    
    var safeBooks: [Book] { books ?? [] }
    
    var orderedBooks: [Book] {
        Self.orderedBooks(from: safeBooks, order: bookOrder)
    }

    /// First `limit` books that have a cover (remote thumbnail or stored image), in relationship order.
    func coverBooks(limit: Int) -> [Book] {
        Array(safeBooks.lazy.filter { $0.thumbnailURL != nil || $0.coverImageData != nil }.prefix(limit))
    }
    
    /// Pure ordering function: places books matching `order` first (retaining only existing books),
    /// followed by any remaining books sorted chronologically by `addedDate`.
    public static func orderedBooks(from books: [Book], order: [UUID]) -> [Book] {
        var bookMap: [UUID: Book] = [:]
        for book in books {
            if bookMap[book.id] == nil {
                bookMap[book.id] = book
            }
        }

        var ordered: [Book] = []
        var seenIDs = Set<UUID>()

        for id in order {
            if let book = bookMap[id], seenIDs.insert(id).inserted {
                ordered.append(book)
            }
        }

        let remaining = books.filter { !seenIDs.contains($0.id) }
        let sortedRemaining = remaining.sorted {
            if $0.addedDate != $1.addedDate {
                return $0.addedDate < $1.addedDate
            }
            return $0.id.uuidString < $1.id.uuidString
        }

        return ordered + sortedRemaining
    }
    
    /// Marks the list as modified now for incremental sync.
    func touch(_ date: Date = Date()) {
        self.updatedAt = date
    }

    init(
        id: UUID = UUID(),
        name: String,
        symbolName: String = "list.bullet.circle.fill",
        createdDate: Date = Date(),
        bookOrder: [UUID] = [],
        updatedAt: Date = Date(),
        coverUpdatedAt: Date? = nil
    ) {
        self.id = id
        self.name = name
        self.symbolName = symbolName
        self.createdDate = createdDate
        self.bookOrder = bookOrder
        self.updatedAt = updatedAt
        self.coverUpdatedAt = coverUpdatedAt
    }
}
