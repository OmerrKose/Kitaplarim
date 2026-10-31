//
//  ReadingStatus+Helpers.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 24.05.2026.
//

import SwiftUI

extension ReadingStatus {
    /// SF Symbol adı
    nonisolated var icon: String {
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
        case .wantToRead:   return AppColors.statusWantToRead
        case .reading:      return AppColors.statusReading
        case .read:         return AppColors.statusRead
        case .didNotFinish: return AppColors.statusDidNotFinish
        }
    }

    /// Xcode String Catalog (Localizable.xcstrings) localized key
    var localizedKey: LocalizedStringKey {
        LocalizedStringKey(rawValue)
    }

    /// Yerelleştirilmiş başlık metni (String)
    nonisolated var localizedTitle: String {
        switch self {
        case .wantToRead:   return String(localized: "Want to Read")
        case .reading:      return String(localized: "Reading")
        case .read:         return String(localized: "Read")
        case .didNotFinish: return String(localized: "Did Not Finish")
        }
    }

    /// Sıralama önceliği (Şu An Okunan -> Okunacak -> Okundu -> Yarım Bırakıldı)
    nonisolated var sortPriority: Int {
        switch self {
        case .reading:      return 0
        case .wantToRead:   return 1
        case .read:         return 2
        case .didNotFinish: return 3
        }
    }
}
