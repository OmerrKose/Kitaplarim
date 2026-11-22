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
                guard let newBook = Book(syncDto: change) else { continue }
                modelContext.insert(newBook)
                inserted += 1

            case .update(let change):
                guard let localBook = bookMap[change.id] else { continue }
                localBook.apply(change)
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

    /// Creates a complete JSON backup file in the local folder off the main actor.
    func createBackup(
        localFolderURL: URL
    ) throws -> URL {
        let booksDescriptor = FetchDescriptor<Book>()
        let books = try modelContext.fetch(booksDescriptor)

        let listsDescriptor = FetchDescriptor<LibraryList>()
        let lists = try modelContext.fetch(listsDescriptor)

        let backupData = KitaplarimBackupData(
            version: "1.2.0",
            backupDate: Date(),
            deviceName: "iPhone",
            books: books.map { KitaplarimBackupData.BookBackupItem($0) },
            lists: lists.map { KitaplarimBackupData.ListBackupItem($0) }
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(backupData)

        let timestamp = AppDateFormatters.backupTimestamp.string(from: Date())
        let filename = "Kitaplarim_Yedek_\(timestamp).kitaplarim"

        if !FileManager.default.fileExists(atPath: localFolderURL.path) {
            try FileManager.default.createDirectory(at: localFolderURL, withIntermediateDirectories: true)
        }

        let localURL = localFolderURL.appendingPathComponent(filename)
        try data.write(to: localURL)

        UserDefaults.standard.removeObject(forKey: "lastSuccessfulBackupTimestamp")
        return localURL
    }

    /// Restores a backup file in the background model context off the main actor.
    func restoreBackup(from data: Data) throws -> (booksAdded: Int, listsAdded: Int) {
        let backup = try JSONCoders.iso8601Decoder.decode(KitaplarimBackupData.self, from: data)

        // 1. Fetch existing to avoid duplicates
        let existingDescriptor = FetchDescriptor<Book>()
        let existingBooks = (try? modelContext.fetch(existingDescriptor)) ?? []
        let existingSignatures = Set(existingBooks.map {
            KitaplarimBackupData.dedupKey(title: $0.title, firstAuthor: $0.authors.first)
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
                let newList = LibraryList(backup: lItem)
                modelContext.insert(newList)
                listMap[lItem.name] = newList
                listsAdded += 1
            }
        }

        var booksAdded = 0
        for bItem in backup.books {
            if let isbn = bItem.isbn?.trimmingCharacters(in: .whitespaces), !isbn.isEmpty, existingISBNs.contains(isbn) {
                continue
            }
            if existingSignatures.contains(KitaplarimBackupData.dedupKey(title: bItem.title, firstAuthor: bItem.authors.first)) {
                continue
            }

            let newBook = Book(backup: bItem, lists: listMap)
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

    /// Imports previewed books from server response into SwiftData in the background.
    func importBooks(_ books: [CSVImportedBookDto]) throws -> Int {
        var added = 0
        for dto in books {
            let newBook = Book(
                title: dto.title,
                authors: dto.authors,
                isbn: dto.isbn13,
                pageCount: dto.pageCount,
                publisher: dto.publisher,
                publishedDate: dto.publishedYear,
                thumbnailURL: dto.effectiveCoverURL,
                genre: dto.genre,
                status: dto.status,
                rating: dto.rating
            )
            newBook.addedDate = dto.dateAdded ?? Date()
            newBook.finishedDate = dto.dateRead
            newBook.personalNotes = dto.notes

            modelContext.insert(newBook)
            added += 1
        }

        if added > 0 {
            try modelContext.save()
        }

        return added
    }
}
