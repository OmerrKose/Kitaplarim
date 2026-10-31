//
//  CSVImportExportService.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 28.08.2026.
//

import Foundation
import SwiftData

nonisolated struct GoodreadsBookRecord: Sendable {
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
        finishedDate: Date? = nil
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
    }
}

nonisolated struct CSVImportExportService: Sendable {

    // MARK: - CSV Line Parser (Handles quotes & escaped commas)
    static func parseCSVLine(_ line: String) -> [String] {
        var fields = [String]()
        var currentField = ""
        var insideQuotes = false

        for char in line {
            if char == "\"" {
                insideQuotes.toggle()
            } else if char == "," && !insideQuotes {
                fields.append(currentField.trimmingCharacters(in: .whitespaces))
                currentField = ""
            } else {
                currentField.append(char)
            }
        }
        fields.append(currentField.trimmingCharacters(in: .whitespaces))

        return fields.map { field in
            var f = field
            if f.hasPrefix("\"") && f.hasSuffix("\"") {
                f = String(f.dropFirst().dropLast())
            }
            return f.replacingOccurrences(of: "\"\"", with: "\"").trimmingCharacters(in: .whitespaces)
        }
    }

    // MARK: - Goodreads CSV Import (Records)
    static func parseGoodreadsRecords(_ csvContent: String) -> [GoodreadsBookRecord] {
        let lines = csvContent.components(separatedBy: .newlines).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        guard lines.count > 1 else { return [] }

        let headerLine = lines[0]
        let headers = parseCSVLine(headerLine).map { $0.lowercased() }

        let titleIdx = headers.firstIndex(of: "title") ?? -1
        let authorIdx = headers.firstIndex(of: "author") ?? -1
        let isbn13Idx = headers.firstIndex(of: "isbn13") ?? headers.firstIndex(of: "isbn") ?? -1
        let pageCountIdx = headers.firstIndex(of: "number of pages") ?? headers.firstIndex(of: "pages") ?? -1
        let publisherIdx = headers.firstIndex(of: "publisher") ?? -1
        let yearIdx = headers.firstIndex(of: "year published") ?? headers.firstIndex(of: "original publication year") ?? -1
        let ratingIdx = headers.firstIndex(of: "my rating") ?? -1
        let shelfIdx = headers.firstIndex(of: "exclusive shelf") ?? headers.firstIndex(of: "bookshelves") ?? -1
        let dateReadIdx = headers.firstIndex(of: "date read") ?? -1
        let dateAddedIdx = headers.firstIndex(of: "date added") ?? -1

        var records = [GoodreadsBookRecord]()
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy/MM/dd"

        for i in 1..<lines.count {
            let row = parseCSVLine(lines[i])
            guard row.count > max(titleIdx, authorIdx), titleIdx >= 0, authorIdx >= 0 else { continue }

            let title = row[titleIdx]
            let author = row[authorIdx]
            guard !title.isEmpty, !author.isEmpty else { continue }

            let cleanedTitle = title.replacingOccurrences(of: "&amp;", with: "&")
            let cleanedAuthor = author.replacingOccurrences(of: "&amp;", with: "&")

            var isbn: String? = nil
            if isbn13Idx >= 0 && isbn13Idx < row.count {
                let rawIsbn = row[isbn13Idx].replacingOccurrences(of: "=", with: "").replacingOccurrences(of: "\"", with: "").trimmingCharacters(in: .whitespaces)
                if !rawIsbn.isEmpty { isbn = rawIsbn }
            }

            var pageCount: Int? = nil
            if pageCountIdx >= 0 && pageCountIdx < row.count, let p = Int(row[pageCountIdx]) {
                pageCount = p
            }

            var publisher: String? = nil
            if publisherIdx >= 0 && publisherIdx < row.count, !row[publisherIdx].isEmpty {
                publisher = row[publisherIdx]
            }

            var year: String? = nil
            if yearIdx >= 0 && yearIdx < row.count, !row[yearIdx].isEmpty {
                year = row[yearIdx]
            }

            var rating: Int? = nil
            if ratingIdx >= 0 && ratingIdx < row.count, let r = Int(row[ratingIdx]), r > 0 {
                rating = r
            }

            var status: ReadingStatus = .wantToRead
            var finishedDate: Date? = nil
            if shelfIdx >= 0 && shelfIdx < row.count {
                let shelf = row[shelfIdx].lowercased()
                if shelf.contains("currently-reading") || shelf.contains("reading") {
                    status = .reading
                } else if shelf.contains("read") {
                    status = .read
                } else {
                    status = .wantToRead
                }
            }

            if dateReadIdx >= 0 && dateReadIdx < row.count, !row[dateReadIdx].isEmpty {
                if let d = dateFormatter.date(from: row[dateReadIdx]) {
                    finishedDate = d
                    status = .read
                }
            }

            var addedDate = Date()
            if dateAddedIdx >= 0 && dateAddedIdx < row.count, !row[dateAddedIdx].isEmpty {
                if let d = dateFormatter.date(from: row[dateAddedIdx]) {
                    addedDate = d
                }
            }

            records.append(GoodreadsBookRecord(
                title: cleanedTitle,
                author: cleanedAuthor,
                isbn: isbn,
                pageCount: pageCount,
                publisher: publisher,
                publishedYear: year,
                status: status,
                rating: rating,
                dateAdded: addedDate,
                finishedDate: finishedDate
            ))
        }

        return records
    }

    // MARK: - Goodreads CSV Import (Legacy Book Objects)
    static func parseGoodreadsCSV(_ csvContent: String) -> [Book] {
        let records = parseGoodreadsRecords(csvContent)
        return records.map { record in
            let newBook = Book(
                title: record.title,
                authors: [record.author],
                isbn: record.isbn,
                pageCount: record.pageCount,
                publisher: record.publisher,
                publishedDate: record.publishedYear,
                status: record.status,
                rating: record.rating
            )
            newBook.addedDate = record.dateAdded
            newBook.finishedDate = record.finishedDate
            return newBook
        }
    }

    // MARK: - Export to CSV String
    static func exportToCSV(books: [Book], locale: Locale = .current) -> String {
        let isTurkish = locale.language.languageCode?.identifier.hasPrefix("tr") ?? true

        let header = isTurkish
            ? "Başlık,Yazar,ISBN,Durum,Puan,Sayfa Sayısı,Yayınevi,Yayın Yılı,Eklenme Tarihi,Bitirilme Tarihi\n"
            : "Title,Author,ISBN,Status,Rating,Page Count,Publisher,Published Year,Date Added,Date Finished\n"

        var csvString = header

        let dateFormatter = DateFormatter()
        dateFormatter.locale = Locale.current
        dateFormatter.dateStyle = .medium
        dateFormatter.timeStyle = .none

        for book in books {
            let title = "\"\(book.title.replacingOccurrences(of: "\"", with: "\"\""))\""
            let author = "\"\(book.authors.joined(separator: ", ").replacingOccurrences(of: "\"", with: "\"\""))\""
            let isbn = book.isbn ?? ""
            let status = isTurkish ? book.status.localizedTitle : book.status.rawValue
            let rating = book.rating != nil ? "\(book.rating!)" : ""
            let pageCount = book.pageCount != nil ? "\(book.pageCount!)" : ""
            let publisher = "\"\(book.publisher?.replacingOccurrences(of: "\"", with: "\"\"") ?? "")\""
            let pubDate = book.publishedDate ?? ""
            let addedDate = dateFormatter.string(from: book.addedDate)
            let finishedDate = book.finishedDate != nil ? dateFormatter.string(from: book.finishedDate!) : ""

            let row = "\(title),\(author),\(isbn),\(status),\(rating),\(pageCount),\(publisher),\(pubDate),\(addedDate),\(finishedDate)\n"
            csvString.append(row)
        }

        return csvString
    }

    // MARK: - Background Export via LibraryBackgroundStore
    static func exportLibraryToCSVFile(
        container: ModelContainer? = nil,
        locale: Locale = .current
    ) async throws -> URL {
        let targetContainer = container ?? AppModelContainer.shared
        let store = LibraryBackgroundStore(modelContainer: targetContainer)
        let csvText = try await store.exportToCSV(locale: locale)

        let tempDir = FileManager.default.temporaryDirectory
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let dateStr = formatter.string(from: Date())
        let fileURL = tempDir.appendingPathComponent("Kitaplarim_Kutuphane_\(dateStr).csv")
        try csvText.write(to: fileURL, atomically: true, encoding: .utf8)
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
