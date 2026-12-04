//
//  Book+Filtering.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 11.05.2026.
//

import Foundation

extension String {
    /// Case- and diacritic-insensitive form used for search comparisons.
    /// Uses fixed POSIX locale + Turkish dotless-i mapping so `İ`, `I`, `ı`, `i` all fold to `i` regardless of device locale.
    nonisolated var searchFolded: String {
        folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .replacingOccurrences(of: "ı", with: "i")
    }
}

struct BookSearchQuery {
    let tokens: [String]

    /// Returns nil for an empty or whitespace-only query, which callers treat as "matches everything".
    init?(_ raw: String) {
        let parts = raw.searchFolded
            .split(whereSeparator: \.isWhitespace)
            .map(String.init)
        guard !parts.isEmpty else { return nil }
        self.tokens = parts
    }

    func matchesText(_ text: String) -> Bool {
        let foldedText = text.searchFolded
        return tokens.allSatisfy { foldedText.contains($0) }
    }

    func matches(_ book: Book) -> Bool {
        var haystack = book.title
        if !book.authors.isEmpty {
            haystack += " " + book.authors.joined(separator: " ")
        }
        if let publisher = book.publisher, !publisher.isEmpty {
            haystack += " " + publisher
        }
        return matchesText(haystack)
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
