//
//  BookGenreNormalizer.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 06.09.2026.
//

import Foundation

/// Cleans, filters and localizes book genres and subjects from external APIs
/// like Google Books (BISAC codes) and OpenLibrary (raw library subject tags).
enum BookGenreNormalizer {

    // Blacklist of meaningless library cataloging, topical, and accessibility tags
    private static let blacklistedTags: Set<String> = [
        "accessible book", "protected daisy", "in library", "open library",
        "borrowable", "internet archive wishlist", "large type books",
        "braille books", "lending library", "overdrive", "fast download",
        "nyt:paperback", "nyt:hardcover", "audiobook", "unabridged",
        "juvenile audience", "reading level", "electronic books", "new york times",
        "source", "description", "table of contents", "subject", "keyword",
        "pleasure", "coats", "clothing", "college students", "students",
        "manners and customs", "interpersonal relations", "social life",
        "general", "miscellaneous"
    ]

    // Pre-approved native Turkish genre keywords
    private static let approvedTurkishGenres: [String: String] = [
        "roman": "Roman",
        "öykü": "Öykü",
        "hikaye": "Öykü / Hikaye",
        "şiir": "Şiir",
        "tarih": "Tarih",
        "felsefe": "Felsefe",
        "psikoloji": "Psikoloji",
        "edebiyat": "Edebiyat",
        "biyografi": "Biyografi",
        "otobiyografi": "Otobiyografi",
        "anı": "Anı & Hatırat",
        "deneme": "Deneme",
        "inceleme": "Araştırma & İnceleme",
        "bilim kurgu": "Bilim Kurgu",
        "fantastik": "Fantastik",
        "polisiye": "Polisiye",
        "gerilim": "Gerilim",
        "korku": "Korku",
        "romantik": "Romantik",
        "aşk": "Romantik",
        "mizah": "Mizah",
        "çizgi roman": "Çizgi Roman",
        "manga": "Manga",
        "çocuk": "Çocuk",
        "masal": "Masal & Çocuk",
        "gençlik": "Gençlik",
        "kişisel gelişim": "Kişisel Gelişim",
        "iş & ekonomi": "İş & Ekonomi",
        "ekonomi": "Ekonomi",
        "finans": "Finans",
        "siyaset": "Siyaset & Politika",
        "politika": "Siyaset & Politika",
        "sosyoloji": "Sosyoloji",
        "din": "Din & Maneviyat",
        "ilahiyat": "İlahiyat",
        "mitoloji": "Mitoloji",
        "sanat": "Sanat & Tasarım",
        "tiyatro": "Tiyatro & Oyun",
        "sağlık": "Sağlık & Yaşam",
        "yemek": "Yemek & Mutfak",
        "gezi": "Gezi & Seyahat",
        "bilim": "Bilim",
        "bilişim": "Bilişim & Yazılım",
        "yazılım": "Bilişim & Yazılım",
        "hukuk": "Hukuk",
        "eğitim": "Eğitim",
        "klasikler": "Klasikler",
        "macera": "Macera",
        "distopya": "Distopya",
        "kurgu": "Kurgu / Roman",
        "kurgu dışı": "Kurgu Dışı"
    ]

    /// Normalizes a single raw genre string into a clean, human-friendly Turkish genre.
    /// Returns nil if the string is just an arbitrary topical tag or metadata artifact.
    static func normalize(_ raw: String?) -> String? {
        guard let raw = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else {
            return nil
        }

        let lower = raw.lowercased()

        // 1. Check blacklist
        for blacklisted in blacklistedTags {
            if lower == blacklisted || lower.contains(blacklisted) {
                return nil
            }
        }

        // 2. Check if already a valid Turkish genre
        for (keyword, displayTitle) in approvedTurkishGenres {
            if lower == keyword || lower.hasPrefix("\(keyword) ") || lower.contains(" \(keyword)") {
                return displayTitle
            }
        }

        // 3. Direct BISAC / English Category Mapping to Natural Turkish Genres
        if lower.contains("science fiction") || lower.contains("sci-fi") {
            return "Bilim Kurgu"
        }
        if lower.contains("fantasy") {
            return "Fantastik"
        }
        if lower.contains("dystopian") || lower.contains("dystopia") {
            return "Distopya"
        }
        if lower.contains("mystery") || lower.contains("detective") || lower.contains("crime") {
            return "Polisiye"
        }
        if lower.contains("thriller") || lower.contains("suspense") {
            return "Gerilim"
        }
        if lower.contains("horror") {
            return "Korku"
        }
        if lower.contains("romance") || lower.contains("love stories") {
            return "Romantik"
        }
        if lower.contains("historical fiction") || (lower.contains("fiction") && lower.contains("history")) {
            return "Tarihi Roman"
        }
        if lower.contains("biography") || lower.contains("autobiography") || lower.contains("memoir") {
            return "Biyografi"
        }
        if lower.contains("philosophy") {
            return "Felsefe"
        }
        if lower.contains("psychology") {
            return "Psikoloji"
        }
        if lower.contains("poetry") || lower.contains("poems") {
            return "Şiir"
        }
        if lower.contains("self-help") || lower.contains("personal growth") {
            return "Kişisel Gelişim"
        }
        if lower.contains("business") || lower.contains("economics") || lower.contains("finance") {
            return "İş & Ekonomi"
        }
        if lower.contains("history") {
            return "Tarih"
        }
        if lower.contains("computers") || lower.contains("programming") || lower.contains("software") {
            return "Bilişim & Yazılım"
        }
        if lower.contains("technology") || lower.contains("engineering") {
            return "Teknoloji & Mühendislik"
        }
        if lower.contains("juvenile") || lower.contains("children") || lower.contains("fairy tales") {
            return "Çocuk & Masal"
        }
        if lower.contains("young adult") {
            return "Genç Yetişkin"
        }
        if lower.contains("comic") || lower.contains("graphic novel") || lower.contains("manga") {
            return "Çizgi Roman & Manga"
        }
        if lower.contains("drama") || lower.contains("plays") || lower.contains("theater") {
            return "Tiyatro & Oyun"
        }
        if lower.contains("religion") || lower.contains("theology") || lower.contains("mythology") {
            return "Din & Mitoloji"
        }
        if lower.contains("art") || lower.contains("design") || lower.contains("photography") {
            return "Sanat & Tasarım"
        }
        if lower.contains("political") || lower.contains("politics") {
            return "Siyaset & Politika"
        }
        if lower.contains("sociology") || lower.contains("social science") {
            return "Sosyoloji"
        }
        if lower.contains("health") || lower.contains("fitness") || lower.contains("diet") {
            return "Sağlık & Yaşam"
        }
        if lower.contains("cooking") || lower.contains("food") {
            return "Yemek & Mutfak"
        }
        if lower.contains("travel") {
            return "Gezi & Seyahat"
        }
        if lower.contains("science") {
            return "Bilim"
        }
        if lower.contains("classics") {
            return "Klasikler"
        }
        if lower.contains("short stories") {
            return "Öykü"
        }
        if lower.contains("literature") || lower.contains("literary") {
            return "Edebiyat"
        }
        if lower.contains("adventure") {
            return "Macera"
        }
        if lower.contains("folklore") || lower.contains("myth") {
            return "Mitoloji & Efsaneler"
        }
        if lower.contains("essays") {
            return "Deneme"
        }
        if lower.contains("humor") || lower.contains("comedy") {
            return "Mizah"
        }
        if lower == "fiction" || lower.hasPrefix("fiction /") || lower.hasPrefix("fiction,") {
            return "Kurgu / Roman"
        }
        if lower == "nonfiction" || lower == "non-fiction" || lower.hasPrefix("non-fiction /") {
            return "Kurgu Dışı"
        }

        // 4. BISAC Multi-segment cleanup: e.g. "BIOGRAPHY & AUTOBIOGRAPHY / Artists, Architects, Photographers"
        if raw.contains("/") {
            let segments = raw.components(separatedBy: "/")
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty && $0.lowercased() != "general" && $0.lowercased() != "genel" }

            for segment in segments {
                if let normalized = normalize(segment) {
                    return normalized
                }
            }
        }

        // 5. If it does not match ANY recognized genre keyword, it's an arbitrary tag
        // (e.g. "pleasure coats", "college students", "coats", "friendship", "new york")
        // Returning nil ensures clean metadata without gibberish tags.
        return nil
    }

    /// Finds the first recognized, valid genre from a list of subjects (e.g. from OpenLibrary)
    static func firstValidGenre(from subjects: [String]?) -> String? {
        guard let subjects = subjects else { return nil }
        for subject in subjects {
            if let normalized = normalize(subject) {
                return normalized
            }
        }
        return nil
    }
}
