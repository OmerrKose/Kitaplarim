//
//  RecentSearch.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 16.02.2026.
//

import Foundation

/// Model representing a recent search entry.
/// Stores both the display text (e.g., book title for barcode scans)
/// and the actual query used for the API search (e.g., ISBN).
struct RecentSearch: Codable, Identifiable, Equatable {
    var id: String { query }
    
    /// The human-readable text shown in the recent searches list
    let displayText: String
    
    /// The actual search query used for the API call
    let query: String
}
