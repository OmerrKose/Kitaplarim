//
//  CSVImportExportService.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 28.08.2026.
//

import Foundation

struct GoodreadsBookRecord {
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
}

struct CSVImportExportService {
    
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
    
    // MARK: - Goodreads CSV Import
    static func parseGoodreadsCSV(_ csvContent: String) -> [Book] {
        let lines = csvContent.components(separatedBy: .newlines).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        guard lines.count > 1 else { return [] }
        
        let headerLine = lines[0]
        let headers = parseCSVLine(headerLine).map { $0.lowercased() }
        
        // Find column indices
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

        var importedBooks = [Book]()
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy/MM/dd"
        
        for i in 1..<lines.count {
            let row = parseCSVLine(lines[i])
            guard row.count > max(titleIdx, authorIdx), titleIdx >= 0, authorIdx >= 0 else { continue }
            
            let title = row[titleIdx]
            let author = row[authorIdx]
            guard !title.isEmpty, !author.isEmpty else { continue }
            
            // Clean title (remove quotes/HTML entities if present)
            let cleanedTitle = title.replacingOccurrences(of: "&amp;", with: "&")
            let cleanedAuthor = author.replacingOccurrences(of: "&amp;", with: "&")
            
            // ISBN
            var isbn: String? = nil
            if isbn13Idx >= 0 && isbn13Idx < row.count {
                let rawIsbn = row[isbn13Idx].replacingOccurrences(of: "=", with: "").replacingOccurrences(of: "\"", with: "").trimmingCharacters(in: .whitespaces)
                if !rawIsbn.isEmpty { isbn = rawIsbn }
            }
            
            // Page Count
            var pageCount: Int? = nil
            if pageCountIdx >= 0 && pageCountIdx < row.count, let p = Int(row[pageCountIdx]) {
                pageCount = p
            }
            
            // Publisher
            var publisher: String? = nil
            if publisherIdx >= 0 && publisherIdx < row.count, !row[publisherIdx].isEmpty {
                publisher = row[publisherIdx]
            }
            
            // Year
            var year: String? = nil
            if yearIdx >= 0 && yearIdx < row.count, !row[yearIdx].isEmpty {
                year = row[yearIdx]
            }
            
            // Rating (1-5)
            var rating: Int? = nil
            if ratingIdx >= 0 && ratingIdx < row.count, let r = Int(row[ratingIdx]), r > 0 {
                rating = r
            }
            
            // Status & Dates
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
            
            let newBook = Book(
                title: cleanedTitle,
                authors: [cleanedAuthor],
                isbn: isbn,
                pageCount: pageCount,
                publisher: publisher,
                publishedDate: year,
                status: status,
                addedDate: addedDate,
                finishedDate: finishedDate,
                rating: rating
            )
            
            importedBooks.append(newBook)
        }
        
        return importedBooks
    }
    
    // MARK: - Export to CSV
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

        func localizedStatus(_ status: ReadingStatus) -> String {
            if isTurkish {
                switch status {
                case .read: return "Okundu"
                case .reading: return "Okunuyor"
                case .wantToRead: return "Okunacak"
                case .didNotFinish: return "Yarım Bırakıldı"
                }
            } else {
                switch status {
                case .read: return "Read"
                case .reading: return "Currently Reading"
                case .wantToRead: return "Want to Read"
                case .didNotFinish: return "Did Not Finish"
                }
            }
        }

        for book in books {
            let title = "\"\(book.title.replacingOccurrences(of: "\"", with: "\"\""))\""
            let author = "\"\(book.authors.joined(separator: ", ").replacingOccurrences(of: "\"", with: "\"\""))\""
            let isbn = book.isbn ?? ""
            let status = localizedStatus(book.status)
            let rating = book.rating.map { String($0) } ?? ""
            let pageCount = book.pageCount.map { String($0) } ?? ""
            let publisher = "\"\(book.publisher?.replacingOccurrences(of: "\"", with: "\"\"") ?? "")\""
            let publishedYear = book.publishedDate ?? ""
            let addedDate = dateFormatter.string(from: book.addedDate)
            let finishedDate = book.finishedDate.map { dateFormatter.string(from: $0) } ?? ""

            let row = "\(title),\(author),\(isbn),\(status),\(rating),\(pageCount),\(publisher),\(publishedYear),\(addedDate),\(finishedDate)\n"
            csvString.append(row)
        }

        return csvString
    }
}
