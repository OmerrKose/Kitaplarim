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
