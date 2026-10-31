//
//  LibraryBackgroundStore.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.10.2026.
//

import Foundation
import SwiftData

@ModelActor
actor LibraryBackgroundStore {


    // MARK: - Sync Support

    /// Builds the list of local changes and tombstones to upload to the backend.
    /// Operates entirely in the background context, returning Sendable DTOs.
    func buildSyncChanges(since: Date?, tombstoneIds: [String]) throws -> [UserBookSyncDto] {
        let descriptor = FetchDescriptor<Book>()
        let books = try modelContext.fetch(descriptor)
        let dtos = books.map { UserBookSyncDto(from: $0) }
        return SyncReconciler.diffForUpload(localBooks: dtos, since: since, tombstoneIds: tombstoneIds)
    }

    /// Reconciles server changes into the background model context.
    /// Deduplicates conflicting IDs by selecting the newest `updatedAt`.
    func reconcileServerChanges(_ changes: [UserBookSyncDto]) throws -> (inserted: Int, updated: Int, deleted: Int) {
        guard !changes.isEmpty else { return (0, 0, 0) }

        let descriptor = FetchDescriptor<Book>()
        let books = try modelContext.fetch(descriptor)

        // Map existing books safely with uniquingKeysWith to avoid duplicate-key crashes
        let bookMap = Dictionary(
            books.map { ($0.id.uuidString, $0) },
            uniquingKeysWith: { first, second in
                first.updatedAt >= second.updatedAt ? first : second
            }
        )

        let localDtos = books.map { UserBookSyncDto(from: $0) }
        let actions = SyncReconciler.reconcile(serverChanges: changes, against: localDtos)

        var inserted = 0
        var updated = 0
        var deleted = 0

        for action in actions {
            switch action {
            case .insert(let change):
                guard let uuid = UUID(uuidString: change.id) else { continue }
                let status = ReadingStatus(rawValue: change.status) ?? .wantToRead
                let newBook = Book(
                    id: uuid,
                    title: change.title,
                    authors: change.authors,
                    isbn: change.isbn13,
                    pageCount: change.pageCount,
                    status: status,
                    rating: change.rating,
                    personalNotes: change.personalNotes,
                    currentPage: change.currentPage
                )
                newBook.lastReadDate = change.lastReadDate
                newBook.updatedAt = change.updatedAt
                if let thumb = change.thumbnailURL, let url = URL(string: thumb) {
                    newBook.thumbnailURL = url
                }
                newBook.loanedTo = change.loanedTo
                newBook.loanedAt = change.loanedAt
                newBook.loanDueDate = change.loanDueDate
                modelContext.insert(newBook)
                inserted += 1

            case .update(let change):
                guard let localBook = bookMap[change.id] else { continue }
                localBook.title = change.title
                localBook.authors = change.authors
                localBook.isbn = change.isbn13 ?? localBook.isbn
                localBook.currentPage = change.currentPage
                if let pCount = change.pageCount { localBook.pageCount = pCount }
                if let status = ReadingStatus(rawValue: change.status) { localBook.status = status }
                localBook.rating = change.rating
                localBook.personalNotes = change.personalNotes
                if let thumb = change.thumbnailURL, let url = URL(string: thumb) {
                    localBook.thumbnailURL = url
                }
                localBook.lastReadDate = change.lastReadDate
                localBook.updatedAt = change.updatedAt
                localBook.loanedTo = change.loanedTo
                localBook.loanedAt = change.loanedAt
                localBook.loanDueDate = change.loanDueDate
                updated += 1

            case .delete(let id):
                guard let localBook = bookMap[id] else { continue }
                modelContext.delete(localBook)
                deleted += 1

            case .noOp:
                break
            }
        }

        if inserted > 0 || updated > 0 || deleted > 0 {
            try modelContext.save()
        }

        return (inserted, updated, deleted)
    }

    // MARK: - Backup Support

    /// Creates a complete JSON backup file in the local and iCloud folders off the main actor.
    func createBackup(
        localFolderURL: URL,
        iCloudFolderURL: URL?
    ) throws -> URL {
        let booksDescriptor = FetchDescriptor<Book>()
        let books = try modelContext.fetch(booksDescriptor)

        let listsDescriptor = FetchDescriptor<LibraryList>()
        let lists = try modelContext.fetch(listsDescriptor)

        let bookItems: [KitaplarimBackupData.BookBackupItem] = books.map { book in
            let quoteItems: [KitaplarimBackupData.QuoteBackupItem]? = book.quotes?.map { q in
                KitaplarimBackupData.QuoteBackupItem(
                    id: q.id,
                    text: q.text,
                    pageNumber: q.pageNumber,
                    dateAdded: q.dateAdded,
                    note: q.note
                )
            }

            let sessionItems: [KitaplarimBackupData.SessionBackupItem]? = book.sessions?.map { s in
                KitaplarimBackupData.SessionBackupItem(
                    id: s.id,
                    date: s.date,
                    durationSeconds: s.durationSeconds,
                    startPage: s.startPage,
                    endPage: s.endPage,
                    notes: s.notes
                )
            }

            let listNames = book.lists?.map { $0.name }

            return KitaplarimBackupData.BookBackupItem(
                id: book.id,
                title: book.title,
                authors: book.authors,
                isbn: book.isbn,
                pageCount: book.pageCount,
                publisher: book.publisher,
                publishedDate: book.publishedDate,
                descriptionText: book.descriptionText,
                genre: book.genre,
                categories: book.categories,
                tags: book.tags,
                translators: book.translators,
                series: book.series,
                seriesNumber: book.seriesNumber,
                languages: book.languages,
                publicationPlace: book.publicationPlace,
                originalPublishedDate: book.originalPublishedDate,
                purchaseDate: book.purchaseDate,
                purchasePrice: book.purchasePrice,
                purchaseCurrency: book.purchaseCurrency,
                statusRaw: book.status.rawValue,
                addedDate: book.addedDate,
                finishedDate: book.finishedDate,
                rating: book.rating,
                personalNotes: book.personalNotes,
                currentPage: book.currentPage,
                quotes: quoteItems,
                sessions: sessionItems,
                listNames: listNames,
                thumbnailURL: book.thumbnailURL?.absoluteString,
                coverImageBase64: book.coverImageData?.base64EncodedString()
            )
        }

        let listItems: [KitaplarimBackupData.ListBackupItem] = lists.map { list in
            KitaplarimBackupData.ListBackupItem(
                id: list.id,
                name: list.name,
                symbolName: list.symbolName,
                hexColor: list.hexColor,
                createdDate: list.createdDate
            )
        }

        let backupData = KitaplarimBackupData(
            version: "1.2.0",
            backupDate: Date(),
            deviceName: "iPhone",
            books: bookItems,
            lists: listItems
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(backupData)

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd_HHmmss"
        let timestamp = formatter.string(from: Date())
        let filename = "Kitaplarim_Yedek_\(timestamp).kitaplarim"

        if !FileManager.default.fileExists(atPath: localFolderURL.path) {
            try FileManager.default.createDirectory(at: localFolderURL, withIntermediateDirectories: true)
        }

        let localURL = localFolderURL.appendingPathComponent(filename)
        try data.write(to: localURL)

        if let iCloudFolderURL {
            if !FileManager.default.fileExists(atPath: iCloudFolderURL.path) {
                try? FileManager.default.createDirectory(at: iCloudFolderURL, withIntermediateDirectories: true)
            }
            let iCloudURL = iCloudFolderURL.appendingPathComponent(filename)
            try? data.write(to: iCloudURL)
        }

        UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: "lastSuccessfulBackupTimestamp")
        return localURL
    }

    /// Restores a backup file in the background model context off the main actor.
    func restoreBackup(from data: Data) throws -> (booksAdded: Int, listsAdded: Int) {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let backup = try decoder.decode(KitaplarimBackupData.self, from: data)

        // 1. Fetch existing to avoid duplicates
        let existingDescriptor = FetchDescriptor<Book>()
        let existingBooks = (try? modelContext.fetch(existingDescriptor)) ?? []
        let existingSignatures = Set(existingBooks.map {
            let t = $0.title.lowercased().trimmingCharacters(in: .whitespaces)
            let a = ($0.authors.first ?? "").lowercased().trimmingCharacters(in: .whitespaces)
            return "\(t)|\(a)"
        })
        let existingISBNs = Set(existingBooks.compactMap { $0.isbn?.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty })

        let listDescriptor = FetchDescriptor<LibraryList>()
        let existingLists = (try? modelContext.fetch(listDescriptor)) ?? []
        var listMap: [String: LibraryList] = [:]
        for l in existingLists {
            listMap[l.name] = l
        }

        var listsAdded = 0
        for lItem in backup.lists {
            if listMap[lItem.name] == nil {
                let newList = LibraryList(
                    id: lItem.id,
                    name: lItem.name,
                    symbolName: lItem.symbolName,
                    createdDate: lItem.createdDate
                )
                newList.hexColor = lItem.hexColor
                modelContext.insert(newList)
                listMap[lItem.name] = newList
                listsAdded += 1
            }
        }

        var booksAdded = 0
        for bItem in backup.books {
            let t = bItem.title.lowercased().trimmingCharacters(in: .whitespaces)
            let a = (bItem.authors.first ?? "").lowercased().trimmingCharacters(in: .whitespaces)
            let sig = "\(t)|\(a)"
            if let isbn = bItem.isbn?.trimmingCharacters(in: .whitespaces), !isbn.isEmpty, existingISBNs.contains(isbn) {
                continue
            }
            if existingSignatures.contains(sig) {
                continue
            }

            let status = ReadingStatus(rawValue: bItem.statusRaw) ?? .wantToRead
            let newBook = Book(
                id: bItem.id,
                title: bItem.title,
                authors: bItem.authors,
                isbn: bItem.isbn,
                pageCount: bItem.pageCount,
                publisher: bItem.publisher,
                publishedDate: bItem.publishedDate,
                descriptionText: bItem.descriptionText,
                genre: bItem.genre,
                categories: bItem.categories,
                tags: bItem.tags,
                translators: bItem.translators,
                series: bItem.series,
                seriesNumber: bItem.seriesNumber,
                languages: bItem.languages,
                publicationPlace: bItem.publicationPlace,
                originalPublishedDate: bItem.originalPublishedDate,
                purchaseDate: bItem.purchaseDate,
                purchasePrice: bItem.purchasePrice,
                purchaseCurrency: bItem.purchaseCurrency,
                status: status,
                addedDate: bItem.addedDate,
                finishedDate: bItem.finishedDate,
                rating: bItem.rating,
                personalNotes: bItem.personalNotes,
                currentPage: bItem.currentPage
            )

            if let thumbString = bItem.thumbnailURL, let url = URL(string: thumbString) {
                newBook.thumbnailURL = url
            }
            if let b64 = bItem.coverImageBase64, let data = Data(base64Encoded: b64) {
                newBook.coverImageData = data
            }

            // Restore quotes
            if let qItems = bItem.quotes {
                newBook.quotes = qItems.map { q in
                    BookQuote(
                        id: q.id,
                        text: q.text,
                        pageNumber: q.pageNumber,
                        dateAdded: q.dateAdded,
                        note: q.note
                    )
                }
            }

            // Restore reading sessions
            if let sItems = bItem.sessions {
                newBook.sessions = sItems.map { s in
                    ReadingSession(
                        id: s.id,
                        date: s.date,
                        durationSeconds: s.durationSeconds,
                        startPage: s.startPage,
                        endPage: s.endPage,
                        notes: s.notes,
                        book: newBook
                    )
                }
            }

            // Restore lists
            if let lNames = bItem.listNames {
                newBook.lists = lNames.compactMap { listMap[$0] }
            }

            modelContext.insert(newBook)
            booksAdded += 1
        }

        try modelContext.save()
        return (booksAdded, listsAdded)
    }

    // MARK: - CSV Import & Export Support

    /// Exports books to CSV format entirely in the background.
    func exportToCSV(locale: Locale = .current) throws -> String {
        let descriptor = FetchDescriptor<Book>()
        let books = try modelContext.fetch(descriptor)
        return CSVImportExportService.exportToCSV(books: books, locale: locale)
    }

    /// Imports Goodreads records into SwiftData in the background.
    func importGoodreadsRecords(_ records: [GoodreadsBookRecord]) throws -> (added: Int, skipped: Int) {
        let existingDescriptor = FetchDescriptor<Book>()
        let existingBooks = (try? modelContext.fetch(existingDescriptor)) ?? []

        var existingISBNs = Set(existingBooks.compactMap { CSVImportExportService.normalizeISBN13($0.isbn) })
        var existingTitleAuthors = Set(existingBooks.map {
            "\(CSVImportExportService.normalizeText($0.title))|\(CSVImportExportService.normalizeText($0.authors.first ?? ""))"
        })

        var added = 0
        var skipped = 0

        for record in records {
            let normISBN = CSVImportExportService.normalizeISBN13(record.isbn)
            let titleAuthorKey = "\(CSVImportExportService.normalizeText(record.title))|\(CSVImportExportService.normalizeText(record.author))"

            if let normISBN, existingISBNs.contains(normISBN) {
                skipped += 1
                continue
            }
            if existingTitleAuthors.contains(titleAuthorKey) {
                skipped += 1
                continue
            }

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

            modelContext.insert(newBook)
            added += 1

            if let normISBN {
                existingISBNs.insert(normISBN)
            }
            existingTitleAuthors.insert(titleAuthorKey)
        }

        if added > 0 {
            try modelContext.save()
        }

        return (added, skipped)
    }
}
