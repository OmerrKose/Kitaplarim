//
//  ReadingStatus+Helpers.swift
//  Kitaplarim
//
//  Ortak durum simgesi ve renk mantığı — 4 ayrı dosyada kopyalanmış switch-case'leri tek yere toplar.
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

    /// Yerelleştirilmiş başlık (Metin kataloğundan otomatik çekilir)
    var localizedTitle: String {
        switch self {
        case .wantToRead: return String(localized: "Want to Read")
        case .reading:    return String(localized: "Reading")
        case .read:       return String(localized: "Read")
        }
    }
}
