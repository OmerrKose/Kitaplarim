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
        case .wantToRead:   return "bookmark.fill"
        case .reading:      return "book.fill"
        case .read:         return "checkmark.circle.fill"
        case .didNotFinish: return "bookmark.slash.fill"
        }
    }

    /// Durum rengi
    var color: Color {
        switch self {
        case .wantToRead:   return .orange
        case .reading:      return .blue
        case .read:         return .green
        case .didNotFinish: return .purple
        }
    }

    /// Xcode String Catalog (Localizable.xcstrings) localized key
    var localizedKey: LocalizedStringKey {
        LocalizedStringKey(rawValue)
    }

    /// Sıralama önceliği (Şu An Okunan -> Okunacak -> Okundu -> Yarım Bırakıldı)
    var sortPriority: Int {
        switch self {
        case .reading:      return 0
        case .wantToRead:   return 1
        case .read:         return 2
        case .didNotFinish: return 3
        }
    }
}
