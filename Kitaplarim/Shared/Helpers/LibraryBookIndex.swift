//
//  LibraryBookIndex.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 22.11.2026.
//

import Foundation

struct LibraryBookIndex {
    private var byISBN: [String: Book] = [:]
    private var byTitle: [String: Book] = [:]

    init(_ books: [Book] = []) {
        byISBN.reserveCapacity(books.count)
        byTitle.reserveCapacity(books.count)
        // First book wins for duplicate keys, matching the previous lookups.
        for book in books {
            if let key = Self.isbnKey(book.isbn), byISBN[key] == nil {
                byISBN[key] = book
            }
            if let key = Self.titleKey(book.title), byTitle[key] == nil {
                byTitle[key] = book
            }
        }
    }

    /// Returns the library book matching the item's ISBN (10 or 13), else its case- and diacritic-insensitive title.
    func existing(for item: BookItem) -> Book? {
        if let key = Self.isbnKey(item.isbn13), let match = byISBN[key] {
            return match
        }
        guard let key = Self.titleKey(item.title) else { return nil }
        return byTitle[key]
    }

    /// Cheap hash of the fields the index depends on, for deciding when to rebuild it.
    static func fingerprint(of books: [Book]) -> Int {
        var hasher = Hasher()
        hasher.combine(books.count)
        for book in books {
            hasher.combine(book.id)
            hasher.combine(book.title)
            hasher.combine(book.isbn)
        }
        return hasher.finalize()
    }

    // Checksum-invalid ISBNs still match on their cleaned digits.
    private static func isbnKey(_ raw: String?) -> String? {
        ISBN.normalizeTo13(raw) ?? ISBN.clean(raw)
    }

    private static func titleKey(_ title: String) -> String? {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed.searchFolded
    }
}
