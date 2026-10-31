//
//  CSVImportExportService.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 28.08.2026.
//

import Foundation
import SwiftData

nonisolated struct CSVImportExportService: Sendable {

    /// Standard Goodreads export header (24 columns)
    static let goodreadsHeader = "Book Id,Title,Author,Author l-f,Additional Authors,ISBN,ISBN13,My Rating,Average Rating,Publisher,Binding,Number of Pages,Year Published,Original Publication Year,Date Read,Date Added,Bookshelves,Bookshelves with positions,Exclusive Shelf,My Review,Spoiler,Private Notes,Read Count,Owned Copies"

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

    static func exportToCSV(books: [Book], locale: Locale = .current) -> String {
        var csvString = goodreadsHeader + "\n"

        let dateFormatter = DateFormatter()
        dateFormatter.locale = Locale(identifier: "en_US_POSIX")
        dateFormatter.timeZone = TimeZone(secondsFromGMT: 0)
        dateFormatter.dateFormat = "yyyy/MM/dd"

        for book in books {
            let bookId = ""
            let title = escapeCSVField(book.title)
            let primaryAuthor = book.authors.first ?? ""
            let author = escapeCSVField(primaryAuthor)
            let authorLf = escapeCSVField(formatAuthorLastFirst(primaryAuthor))
            let additionalAuthors = book.authors.count > 1
                ? escapeCSVField(book.authors.dropFirst().joined(separator: ", "))
                : ""

            let rawIsbn = (book.isbn ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let cleanIsbn = rawIsbn.filter { $0.isNumber || $0 == "X" || $0 == "x" }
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
        locale: Locale = .current,
        includeBOM: Bool = true
    ) async throws -> URL {
        let targetContainer = container ?? AppModelContainer.shared
        let store = LibraryBackgroundStore(modelContainer: targetContainer)
        let csvText = try await store.exportToCSV(locale: locale)

        let tempDir = FileManager.default.temporaryDirectory
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let dateStr = formatter.string(from: Date())
        let fileURL = tempDir.appendingPathComponent("Kitaplarim_Kutuphane_\(dateStr).csv")

        let fullContent = includeBOM ? (utf8BOM + csvText) : csvText
        try fullContent.write(to: fileURL, atomically: true, encoding: .utf8)
        return fileURL
    }
}
