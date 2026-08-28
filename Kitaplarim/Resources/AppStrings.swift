//
//  AppStrings.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 28.08.2026.
//

import SwiftUI

enum AppStrings {
    // MARK: - Reading Status Titles
    enum ReadingStatusTitle {
        static func title(for status: ReadingStatus) -> String {
            switch status {
            case .wantToRead: return "Okunacak"
            case .reading:    return "Okunuyor"
            case .read:       return "Okunan"
            }
        }
        
        static func localizedKey(for status: ReadingStatus) -> LocalizedStringKey {
            switch status {
            case .wantToRead: return LocalizedStringKey("Want to Read")
            case .reading:    return LocalizedStringKey("Reading")
            case .read:       return LocalizedStringKey("Read")
            }
        }
    }
    
    // MARK: - Navigation Titles
    enum Titles {
        static let library = "Kitaplığım"
        static let lists = "Özel Listeler"
        static let settings = "Ayarlar"
        static let search = "Kitap Arama"
        static let readingAnalytics = "Okuma Analizi & Hedefler"
        static let dataManagement = "Veri Aktarımı & Yedekleme"
        static let quotesAndNotes = "Alıntılar & Notlar"
    }

    // MARK: - Common Buttons
    enum Buttons {
        static let addToLibrary = "Kütüphaneye Ekle"
        static let scanQuote = "Alıntı Tara"
        static let addQuote = "Alıntı Ekle"
        static let selectCSV = "Goodreads CSV Dosyası Seç"
        static let shareCSV = "Kütüphaneyi CSV Olarak Paylaş"
        static let edit = "Düzenle"
        static let save = "Kaydet"
        static let cancel = "İptal"
        static let done = "Bitti"
        static let delete = "Sil"
        static let deleteAll = "Tüm Kitapları Sil"
    }

    // MARK: - Information Messages & Notes
    enum Messages {
        static let dataStorageNote = "Tüm kitaplarınız, listeleriniz ve okuma ilerlemeniz cihazınızda yerel ve CloudKit ile iCloud hesabınızda güvenle saklanır."
        static let emptyLibraryDescription = "Kütüphanenizde henüz kitap bulunmuyor. Arama sekmesinden veya barkod tarayıcı ile kitap ekleyebilirsiniz."
        static let emptyQuotesDescription = "Kitabınızdan beğendiğiniz cümleleri kamerayla veya elle ekleyebilirsiniz."
        static let emptySearchDescription = "Kitap adı, yazar veya ISBN numarası yazarak arama yapabilirsiniz."
    }
}

// MARK: - ReadingStatus Helper Extension
extension ReadingStatus {
    var localizedTitle: String {
        AppStrings.ReadingStatusTitle.title(for: self)
    }
    
    var localizedKey: LocalizedStringKey {
        AppStrings.ReadingStatusTitle.localizedKey(for: self)
    }
}
