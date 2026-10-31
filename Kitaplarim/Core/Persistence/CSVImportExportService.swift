//
//  CSVImportExportService.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 28.08.2026.
//

import Foundation
import SwiftData

nonisolated struct GoodreadsBookRecord: Sendable, Identifiable {
    var id: String {
        if let isbn, !isbn.isEmpty { return isbn }
        return "\(title)|\(author)"
    }
    var title: String
    var author: String
    var isbn: String?
    var pageCount: Int?
    var publisher: String?
    var publishedYear: String?
    var status: ReadingStatus
    var rating: Int?
    var dateAdded: Date
    var finishedDate: Date?
    var personalNotes: String?

    init(
        title: String,
        author: String,
        isbn: String? = nil,
        pageCount: Int? = nil,
        publisher: String? = nil,
        publishedYear: String? = nil,
        status: ReadingStatus = .wantToRead,
        rating: Int? = nil,
        dateAdded: Date = Date(),
        finishedDate: Date? = nil,
        personalNotes: String? = nil
    ) {
        self.title = title
        self.author = author
        self.isbn = isbn
        self.pageCount = pageCount
        self.publisher = publisher
        self.publishedYear = publishedYear
        self.status = status
        self.rating = rating
        self.dateAdded = dateAdded
        self.finishedDate = finishedDate
        self.personalNotes = personalNotes
    }
}

nonisolated struct CSVImportAnalysis: Sendable {
    var validRecords: [GoodreadsBookRecord]
    var newRecords: [GoodreadsBookRecord]
    var existingCount: Int
    var invalidCount: Int

    var newCount: Int { newRecords.count }
    var totalRows: Int { validRecords.count + invalidCount }
}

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

    // MARK: - Single Line Parser (Compatibility)

    static func parseCSVLine(_ line: String) -> [String] {
        let rows = parseCSVRows(line)
        return rows.first ?? []
    }

    // MARK: - RFC 4180 Multi-line CSV Parser

    /// Parses full CSV text handling quoted fields with commas, escaped quotes (""), and embedded newlines.
    static func parseCSVRows(_ csvContent: String) -> [[String]] {
        var text = csvContent
        if text.hasPrefix(utf8BOM) {
            text.removeFirst()
        }

        var rows: [[String]] = []
        var currentRow: [String] = []
        var currentField = ""
        var insideQuotes = false

        var index = text.startIndex
        while index < text.endIndex {
            let char = text[index]

            if insideQuotes {
                if char == "\"" {
                    let next = text.index(after: index)
                    if next < text.endIndex && text[next] == "\"" {
                        currentField.append("\"")
                        index = next
                    } else {
                        insideQuotes = false
                    }
                } else {
                    currentField.append(char)
                }
            } else {
                if char == "\"" {
                    if currentField.trimmingCharacters(in: .whitespaces).isEmpty {
                        currentField = ""
                        insideQuotes = true
                    } else {
                        currentField.append(char)
                    }
                } else if char == "," {
                    currentRow.append(cleanFieldAfterParse(currentField))
                    currentField = ""
                } else if char == "\r" {
                    let next = text.index(after: index)
                    if next < text.endIndex && text[next] == "\n" {
                        index = next
                    }
                    currentRow.append(cleanFieldAfterParse(currentField))
                    currentField = ""
                    if !isRowBlank(currentRow) {
                        rows.append(currentRow)
                    }
                    currentRow = []
                } else if char == "\n" {
                    currentRow.append(cleanFieldAfterParse(currentField))
                    currentField = ""
                    if !isRowBlank(currentRow) {
                        rows.append(currentRow)
                    }
                    currentRow = []
                } else {
                    currentField.append(char)
                }
            }
            index = text.index(after: index)
        }

        if !currentField.isEmpty || !currentRow.isEmpty {
            currentRow.append(cleanFieldAfterParse(currentField))
            if !isRowBlank(currentRow) {
                rows.append(currentRow)
            }
        }

        return rows
    }

    private static func cleanFieldAfterParse(_ field: String) -> String {
        var f = field.trimmingCharacters(in: .whitespaces)
        if f.hasPrefix("\"") && f.hasSuffix("\"") && f.count >= 2 {
            f = String(f.dropFirst().dropLast()).replacingOccurrences(of: "\"\"", with: "\"")
        }
        return f.trimmingCharacters(in: .whitespaces)
    }

    private static func isRowBlank(_ row: [String]) -> Bool {
        row.allSatisfy { $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    // MARK: - ISBN & Normalization Helpers

    /// Cleans ISBN representations including `="978..."`, hyphens, quotes, and whitespace.
    static func cleanISBN(_ raw: String) -> String? {
        var cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.hasPrefix("=") {
            cleaned = String(cleaned.dropFirst()).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        cleaned = cleaned.replacingOccurrences(of: "\"", with: "")
            .replacingOccurrences(of: "-", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        cleaned = cleaned.filter { $0.isNumber || $0 == "X" || $0 == "x" }
        return cleaned.isEmpty ? nil : cleaned
    }

    /// Normalizes ISBN to 13-digit format so ISBN-10 and ISBN-13 of the same book match.
    static func normalizeISBN13(_ raw: String?) -> String? {
        guard let clean = cleanISBN(raw ?? "") else { return nil }
        if clean.count == 13 {
            return clean
        }
        if clean.count == 10 {
            let core = "978" + clean.prefix(9)
            var sum = 0
            for (index, char) in core.enumerated() {
                guard let digit = char.wholeNumberValue else { return clean }
                sum += digit * (index % 2 == 0 ? 1 : 3)
            }
            let checkDigit = (10 - (sum % 10)) % 10
            return core + String(checkDigit)
        }
        return clean
    }

    /// Normalizes title or author text for diacritic/case-insensitive comparison.
    static func normalizeText(_ text: String) -> String {
        let lower = text
            .replacingOccurrences(of: "İ", with: "i")
            .replacingOccurrences(of: "I", with: "i")
            .replacingOccurrences(of: "ı", with: "i")
            .lowercased()
        let folded = lower.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en_US"))
        let filtered = folded.components(separatedBy: CharacterSet.alphanumerics.inverted).filter { !$0.isEmpty }
        return filtered.joined(separator: " ")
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

    /// Flexible date parser supporting Goodreads, StoryGraph, and ISO formats.
    static func parseDate(_ raw: String?) -> Date? {
        guard let raw = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else { return nil }
        var candidate = raw
        if candidate.contains(" to ") {
            candidate = candidate.components(separatedBy: " to ").last ?? candidate
        } else if candidate.contains(";") {
            candidate = candidate.components(separatedBy: ";").last ?? candidate
        } else if candidate.contains(",") && !candidate.contains("/") {
            candidate = candidate.components(separatedBy: ",").last ?? candidate
        }
        candidate = candidate.trimmingCharacters(in: .whitespacesAndNewlines)

        let formats = [
            "yyyy/MM/dd",
            "yyyy-MM-dd",
            "yyyy/MM/dd HH:mm:ss",
            "yyyy-MM-dd HH:mm:ss",
            "yyyy/MM/dd HH:mm",
            "yyyy-MM-dd HH:mm",
            "dd/MM/yyyy",
            "MM/dd/yyyy"
        ]

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)

        for format in formats {
            formatter.dateFormat = format
            if let date = formatter.date(from: candidate) {
                return date
            }
        }
        return nil
    }

    /// Maps shelf or status text from Goodreads/StoryGraph to ReadingStatus.
    static func mapReadingStatus(shelf: String?, readStatus: String?, finishedDate: Date?) -> ReadingStatus {
        let combined = "\(shelf ?? "") \(readStatus ?? "")".lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        if combined.contains("did-not-finish") || combined.contains("dnf") || combined.contains("abandoned") {
            return .didNotFinish
        }
        if combined.contains("currently-reading") || combined.contains("reading") || combined == "current" {
            return .reading
        }
        if (combined.contains("read") && !combined.contains("to-read") && !combined.contains("want-to-read")) {
            return .read
        }
        if combined.contains("to-read") || combined.contains("want-to-read") || combined.contains("to read") {
            return .wantToRead
        }
        if finishedDate != nil {
            return .read
        }
        return .wantToRead
    }

    // MARK: - CSV Import Analysis & Previews

    static func analyzeCSVContent(
        _ csvContent: String,
        existingBooks: [Book]
    ) -> CSVImportAnalysis {
        let existingISBNs = Set(existingBooks.compactMap { normalizeISBN13($0.isbn) })
        let existingTitleAuthors = Set(existingBooks.map {
            "\(normalizeText($0.title))|\(normalizeText($0.authors.first ?? ""))"
        })
        return analyzeCSVContent(
            csvContent,
            existingISBNs: existingISBNs,
            existingTitleAuthors: existingTitleAuthors
        )
    }

    static func analyzeCSVContent(
        _ csvContent: String,
        existingISBNs: Set<String>,
        existingTitleAuthors: Set<String>
    ) -> CSVImportAnalysis {
        let rows = parseCSVRows(csvContent)
        guard rows.count > 1 else {
            return CSVImportAnalysis(
                validRecords: [],
                newRecords: [],
                existingCount: 0,
                invalidCount: rows.isEmpty ? 0 : 1
            )
        }

        let headers = rows[0].map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }

        func findIndex(of names: [String]) -> Int {
            for name in names {
                if let idx = headers.firstIndex(of: name) {
                    return idx
                }
            }
            return -1
        }

        let titleIdx = findIndex(of: ["title", "book title", "başlık"])
        let authorIdx = findIndex(of: ["author", "authors", "yazar", "primary author"])
        let authorLfIdx = findIndex(of: ["author l-f"])
        let isbn13Idx = findIndex(of: ["isbn13", "isbn/uid", "isbn-13"])
        let isbnIdx = findIndex(of: ["isbn", "isbn-10"])
        let pageCountIdx = findIndex(of: ["number of pages", "pages", "page count", "sayfa sayısı", "sayfa"])
        let publisherIdx = findIndex(of: ["publisher", "yayınevi"])
        let yearIdx = findIndex(of: ["year published", "original publication year", "publication year", "published year", "yayın yılı"])
        let ratingIdx = findIndex(of: ["my rating", "star rating", "rating", "puan"])
        let shelfIdx = findIndex(of: ["exclusive shelf", "read status", "bookshelves", "status", "durum"])
        let dateReadIdx = findIndex(of: ["date read", "last date read", "dates read", "date finished", "bitirilme tarihi", "bitirme tarihi"])
        let dateAddedIdx = findIndex(of: ["date added", "eklenme tarihi", "added date"])
        let reviewIdx = findIndex(of: ["my review", "review", "private notes", "notes", "notlar", "inceleme"])

        guard titleIdx >= 0 else {
            return CSVImportAnalysis(
                validRecords: [],
                newRecords: [],
                existingCount: 0,
                invalidCount: rows.count - 1
            )
        }

        var seenISBNs = existingISBNs
        var seenTitleAuthors = existingTitleAuthors
        var validRecords: [GoodreadsBookRecord] = []
        var newRecords: [GoodreadsBookRecord] = []
        var existingCount = 0
        var invalidCount = 0

        for i in 1..<rows.count {
            let row = rows[i]
            guard titleIdx < row.count else {
                invalidCount += 1
                continue
            }

            let rawTitle = row[titleIdx].trimmingCharacters(in: .whitespacesAndNewlines)
            guard !rawTitle.isEmpty else {
                invalidCount += 1
                continue
            }

            var author = ""
            if authorIdx >= 0 && authorIdx < row.count && !row[authorIdx].trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                author = row[authorIdx].trimmingCharacters(in: .whitespacesAndNewlines)
            } else if authorLfIdx >= 0 && authorLfIdx < row.count && !row[authorLfIdx].trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                author = row[authorLfIdx].trimmingCharacters(in: .whitespacesAndNewlines)
            }

            let cleanedTitle = rawTitle.replacingOccurrences(of: "&amp;", with: "&")
            let cleanedAuthor = author.replacingOccurrences(of: "&amp;", with: "&")

            var isbn: String? = nil
            if isbn13Idx >= 0 && isbn13Idx < row.count, let clean13 = cleanISBN(row[isbn13Idx]) {
                isbn = clean13
            } else if isbnIdx >= 0 && isbnIdx < row.count, let clean = cleanISBN(row[isbnIdx]) {
                isbn = clean
            }

            var pageCount: Int? = nil
            if pageCountIdx >= 0 && pageCountIdx < row.count {
                let rawPages = row[pageCountIdx].filter { $0.isNumber }
                if let p = Int(rawPages), p > 0 {
                    pageCount = p
                }
            }

            var publisher: String? = nil
            if publisherIdx >= 0 && publisherIdx < row.count {
                let pub = row[publisherIdx].trimmingCharacters(in: .whitespacesAndNewlines)
                if !pub.isEmpty { publisher = pub }
            }

            var year: String? = nil
            if yearIdx >= 0 && yearIdx < row.count {
                let y = extractYear(from: row[yearIdx])
                if !y.isEmpty { year = y }
            }

            var rating: Int? = nil
            if ratingIdx >= 0 && ratingIdx < row.count {
                let rawRating = row[ratingIdx].trimmingCharacters(in: .whitespacesAndNewlines)
                if let d = Double(rawRating) {
                    let rounded = Int(round(d))
                    if rounded >= 1 && rounded <= 5 {
                        rating = rounded
                    }
                }
            }

            var finishedDate: Date? = nil
            if dateReadIdx >= 0 && dateReadIdx < row.count {
                finishedDate = parseDate(row[dateReadIdx])
            }

            let shelfValue = shelfIdx >= 0 && shelfIdx < row.count ? row[shelfIdx] : nil
            let status = mapReadingStatus(shelf: shelfValue, readStatus: nil, finishedDate: finishedDate)

            var addedDate = Date()
            if dateAddedIdx >= 0 && dateAddedIdx < row.count, let d = parseDate(row[dateAddedIdx]) {
                addedDate = d
            }

            var personalNotes: String? = nil
            if reviewIdx >= 0 && reviewIdx < row.count {
                let notes = row[reviewIdx].trimmingCharacters(in: .whitespacesAndNewlines)
                if !notes.isEmpty {
                    personalNotes = notes
                }
            }

            let record = GoodreadsBookRecord(
                title: cleanedTitle,
                author: cleanedAuthor,
                isbn: isbn,
                pageCount: pageCount,
                publisher: publisher,
                publishedYear: year,
                status: status,
                rating: rating,
                dateAdded: addedDate,
                finishedDate: finishedDate,
                personalNotes: personalNotes
            )

            validRecords.append(record)

            var isDuplicate = false
            let normISBN = normalizeISBN13(isbn)
            let titleAuthorKey = "\(normalizeText(cleanedTitle))|\(normalizeText(cleanedAuthor))"

            if let normISBN, seenISBNs.contains(normISBN) {
                isDuplicate = true
            } else if seenTitleAuthors.contains(titleAuthorKey) {
                isDuplicate = true
            }

            if isDuplicate {
                existingCount += 1
            } else {
                newRecords.append(record)
                if let normISBN {
                    seenISBNs.insert(normISBN)
                }
                seenTitleAuthors.insert(titleAuthorKey)
            }
        }

        return CSVImportAnalysis(
            validRecords: validRecords,
            newRecords: newRecords,
            existingCount: existingCount,
            invalidCount: invalidCount
        )
    }

    // MARK: - Goodreads CSV Import (Records)

    static func parseGoodreadsRecords(_ csvContent: String) -> [GoodreadsBookRecord] {
        let analysis = analyzeCSVContent(csvContent, existingISBNs: [], existingTitleAuthors: [])
        return analysis.validRecords
    }

    // MARK: - Goodreads CSV Import (Legacy Book Objects)

    static func parseGoodreadsCSV(_ csvContent: String) -> [Book] {
        let records = parseGoodreadsRecords(csvContent)
        return records.map { record in
            let newBook = Book(
                title: record.title,
                authors: record.author.isEmpty ? [] : [record.author],
                isbn: record.isbn,
                pageCount: record.pageCount,
                publisher: record.publisher,
                publishedDate: record.publishedYear,
                status: record.status,
                rating: record.rating
            )
            newBook.addedDate = record.dateAdded
            newBook.finishedDate = record.finishedDate
            newBook.personalNotes = record.personalNotes
            return newBook
        }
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

            let cleanIsbn = cleanISBN(book.isbn ?? "")
            let isbnField: String
            let isbn13Field: String

            if let cleanIsbn {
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

    // MARK: - Background Import via LibraryBackgroundStore

    static func importGoodreadsCSV(
        from fileURL: URL,
        container: ModelContainer? = nil
    ) async throws -> (added: Int, skipped: Int) {
        let hasAccess = fileURL.startAccessingSecurityScopedResource()
        defer {
            if hasAccess {
                fileURL.stopAccessingSecurityScopedResource()
            }
        }
        let csvData = try String(contentsOf: fileURL, encoding: .utf8)
        let records = parseGoodreadsRecords(csvData)
        let targetContainer = container ?? AppModelContainer.shared
        let store = LibraryBackgroundStore(modelContainer: targetContainer)
        return try await store.importGoodreadsRecords(records)
    }
}
