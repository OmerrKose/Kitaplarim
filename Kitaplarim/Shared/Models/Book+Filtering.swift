//
//  Book+Filtering.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 11.05.2026.
//

import Foundation

extension Book {
    /// Kitabın verilen arama sorgusu ile eşleşip eşleşmediğini kontrol eder.
    /// Başlık, yazar ve yayınevi alanlarında case-insensitive ve diacritic-insensitive arama yapar.
    func matches(query: String) -> Bool {
        guard !query.isEmpty else { return true }
        
        let q = query.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
        
        // Başlıkta arama
        if title.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current).contains(q) {
            return true
        }
        
        // Yazarlarda arama
        if authors.contains(where: {
            $0.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current).contains(q)
        }) {
            return true
        }
        
        // Yayınevinde arama
        if let pub = publisher, pub.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current).contains(q) {
            return true
        }
        
        return false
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
