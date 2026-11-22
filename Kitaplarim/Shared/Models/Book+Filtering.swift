//
//  Book+Filtering.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 11.05.2026.
//

import Foundation

extension String {
    /// Case- and diacritic-insensitive form used for search comparisons.
    nonisolated var searchFolded: String {
        folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
    }
}

struct BookSearchQuery {
    let folded: String

    /// Returns nil for an empty query, which callers treat as "matches everything".
    init?(_ raw: String) {
        guard !raw.isEmpty else { return nil }
        folded = raw.searchFolded
    }

    func matches(_ book: Book) -> Bool {
        book.title.searchFolded.contains(folded)
            || book.authors.contains { $0.searchFolded.contains(folded) }
            || (book.publisher?.searchFolded.contains(folded) ?? false)
    }
}

extension Book {
    /// Case- and diacritic-insensitive match on title, authors and publisher; an empty query matches.
    /// Prefer building one `BookSearchQuery` when filtering a collection.
    func matches(query: String) -> Bool {
        BookSearchQuery(query)?.matches(self) ?? true
    }
}

// MARK: - Lightweight collection fingerprint for change detection

extension [Book] {
    /// A cheap integer fingerprint combining count, statuses, and pages.
    /// Much cheaper than building a [String] array for onChange comparison.
    var widgetFingerprint: Int {
        var hasher = Hasher()
        hasher.combine(count)
        for book in self {
            hasher.combine(book.id)
            hasher.combine(book.currentPage ?? 0)
            hasher.combine(book.status.rawValue)
            hasher.combine(Int(book.lastReadDate?.timeIntervalSince1970 ?? 0))
        }
        return hasher.finalize()
    }
}
