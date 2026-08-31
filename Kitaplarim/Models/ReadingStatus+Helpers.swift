//
//  ReadingStatus+Helpers.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 24.05.2026.
//

import SwiftUI

extension ReadingStatus {
    /// SF Symbol adı
    var icon: String {
        switch self {
        case .wantToRead: return "bookmark.fill"
        case .reading:    return "book.fill"
        case .read:       return "checkmark.circle.fill"
        }
    }

    /// Durum rengi
    var color: Color {
        switch self {
        case .wantToRead: return .orange
        case .reading:    return .blue
        case .read:       return .green
        }
    }

    /// Xcode String Catalog (Localizable.xcstrings) localized key
    var localizedKey: LocalizedStringKey {
        LocalizedStringKey(rawValue)
    }
}
