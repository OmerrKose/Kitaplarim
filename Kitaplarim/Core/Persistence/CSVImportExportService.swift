//
//  CSVImportExportService.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 28.08.2026.
//

import Foundation
import SwiftData

nonisolated struct CSVImportExportService: Sendable {

    /// Goodreads export columns (24). English names are the Goodreads standard; Turkish names
    /// are used when the device language is Turkish. The backend import accepts both.
    static let goodreadsColumns: [(en: String, tr: String)] = [
        ("Book Id", "Kitap No"),
        ("Title", "Başlık"),
        ("Author", "Yazar"),
        ("Author l-f", "Yazar (Soyadı-Adı)"),
        ("Additional Authors", "Diğer Yazarlar"),
        ("ISBN", "ISBN"),
        ("ISBN13", "ISBN13"),
        ("My Rating", "Puanım"),
        ("Average Rating", "Ortalama Puan"),
        ("Publisher", "Yayınevi"),
        ("Binding", "Cilt"),
        ("Number of Pages", "Sayfa Sayısı"),
        ("Year Published", "Yayın Yılı"),
        ("Original Publication Year", "İlk Yayın Yılı"),
        ("Date Read", "Bitirme Tarihi"),
        ("Date Added", "Eklenme Tarihi"),
        ("Bookshelves", "Raflar"),
        ("Bookshelves with positions", "Raf Konumları"),
        ("Exclusive Shelf", "Durum"),
        ("My Review", "İncelemem"),
        ("Spoiler", "Sürpriz Bozan"),
        ("Private Notes", "Özel Notlar"),
        ("Read Count", "Okuma Sayısı"),
        ("Owned Copies", "Sahip Olunan Kopya")
    ]

    /// The device's primary language (not the app's), as the user expects the file to match it.
    static var deviceLocale: Locale {
        Locale(identifier: Locale.preferredLanguages.first ?? "en")
    }

    static func header(for locale: Locale) -> String {
        let turkish = locale.language.languageCode == .turkish
        return goodreadsColumns.map { escapeCSVField(turkish ? $0.tr : $0.en) }.joined(separator: ",")
    }

    /// UTF-8 Byte Order Mark for Excel compatibility
    static let utf8BOM = "\u{FEFF}"

    // MARK: - RFC 4180 Escaping

    /// Escapes a CSV field per RFC 4180: wraps in quotes if it contains commas, quotes, or newlines,
    /// and escapes existing double quotes as two double quotes ("").
    static func escapeCSVField(_ field: String) -> String {
        if field.contains("\"") || field.contains(",") || field.contains("\n") || field.contains("\r") {
            let escaped = field.replacingOccurrences(of: "\"", with: "\"\"")
            return "\"\(escaped)\""
        }
        return field
    }

    /// Converts "First Last" to "Last, First" if needed for Goodreads export.
    static func formatAuthorLastFirst(_ author: String) -> String {
        let trimmed = author.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }
        if trimmed.contains(",") { return trimmed }
        let parts = trimmed.split(whereSeparator: { $0.isWhitespace }).map(String.init)
        guard parts.count > 1 else { return trimmed }
        let last = parts.last!
        let first = parts.dropLast().joined(separator: " ")
        return "\(last), \(first)"
    }

    /// Extracts 4-digit publication year.
    static func extractYear(from dateString: String?) -> String {
        guard let dateString = dateString?.trimmingCharacters(in: .whitespacesAndNewlines), !dateString.isEmpty else { return "" }
        if let match = dateString.range(of: #"\b\d{4}\b"#, options: .regularExpression) {
            return String(dateString[match])
        }
        return dateString
    }

    // MARK: - Export to CSV String (Goodreads Standard Schema)

    static func exportToCSV(books: [Book], locale: Locale = deviceLocale) -> String {
        var csvString = header(for: locale) + "\n"

        let dateFormatter = AppDateFormatters.csvDate

        for book in books {
            let bookId = ""
            let title = escapeCSVField(book.title)
            let primaryAuthor = book.authors.first ?? ""
            let author = escapeCSVField(primaryAuthor)
            let authorLf = escapeCSVField(formatAuthorLastFirst(primaryAuthor))
            let additionalAuthors = book.authors.count > 1
                ? escapeCSVField(book.authors.dropFirst().joined(separator: ", "))
                : ""

            let cleanIsbn = ISBN.clean(book.isbn) ?? ""
            let isbnField: String
            let isbn13Field: String

            if !cleanIsbn.isEmpty {
                if cleanIsbn.count == 10 {
                    isbnField = "=\"\(cleanIsbn)\""
                    isbn13Field = "=\"\""
                } else {
                    isbnField = "=\"\""
                    isbn13Field = "=\"\(cleanIsbn)\""
                }
            } else {
                isbnField = "=\"\""
                isbn13Field = "=\"\""
            }

            let myRating = book.rating != nil ? "\(book.rating!)" : "0"
            let averageRating = ""
            let publisher = escapeCSVField(book.publisher ?? "")
            let binding = ""
            let numberOfPages = book.pageCount != nil ? "\(book.pageCount!)" : ""
            let yearPublished = extractYear(from: book.publishedDate)
            let originalPubYear = extractYear(from: book.originalPublishedDate ?? book.publishedDate)
            let dateRead = book.finishedDate != nil ? dateFormatter.string(from: book.finishedDate!) : ""
            let dateAdded = dateFormatter.string(from: book.addedDate)
            let bookshelves = escapeCSVField(book.tags?.joined(separator: ", ") ?? "")
            let bookshelvesPositions = ""

            let exclusiveShelf: String
            switch book.status {
            case .read:
                exclusiveShelf = "read"
            case .reading:
                exclusiveShelf = "currently-reading"
            case .wantToRead:
                exclusiveShelf = "to-read"
            case .didNotFinish:
                exclusiveShelf = "did-not-finish"
            }

            let myReview = escapeCSVField(book.personalNotes ?? "")
            let spoiler = ""
            let privateNotes = ""
            let readCount = book.status == .read ? "1" : "0"
            let ownedCopies = "0"

            let row = [
                bookId,
                title,
                author,
                authorLf,
                additionalAuthors,
                isbnField,
                isbn13Field,
                myRating,
                averageRating,
                publisher,
                binding,
                numberOfPages,
                yearPublished,
                originalPubYear,
                dateRead,
                dateAdded,
                bookshelves,
                bookshelvesPositions,
                exclusiveShelf,
                myReview,
                spoiler,
                privateNotes,
                readCount,
                ownedCopies
            ].joined(separator: ",")

            csvString.append(row + "\n")
        }

        return csvString
    }

    // MARK: - Background Export via LibraryBackgroundStore

    static func exportLibraryToCSVFile(
        container: ModelContainer? = nil,
        locale: Locale = deviceLocale,
        includeBOM: Bool = true
    ) async throws -> URL {
        let targetContainer = container ?? AppModelContainer.shared
        let store = LibraryBackgroundStore(modelContainer: targetContainer)
        let csvText = try await store.exportToCSV(locale: locale)

        let tempDir = FileManager.default.temporaryDirectory
        let dateStr = AppDateFormatters.isoDate.string(from: Date())
        let fileURL = tempDir.appendingPathComponent("Kitaplarim_Kutuphane_\(dateStr).csv")

        let fullContent = includeBOM ? (utf8BOM + csvText) : csvText
        try fullContent.write(to: fileURL, atomically: true, encoding: .utf8)
        return fileURL
    }
}
