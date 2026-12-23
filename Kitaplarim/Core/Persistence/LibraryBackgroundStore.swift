//
//  LibraryBackgroundStore.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.10.2026.
//

import Foundation
import SwiftData

nonisolated public struct PendingDeletion: Codable, Sendable, Equatable {
    public enum Kind: String, Codable, Sendable, Equatable {
        case book
        case list
        case session
    }

    public let kind: Kind
    public let id: String
    public let deletedAt: Date

    public init(kind: Kind, id: String, deletedAt: Date = Date()) {
        self.kind = kind
        self.id = id
        self.deletedAt = deletedAt
    }
}

nonisolated struct SyncBlobUploadItem: Sendable {
    let kind: String
    let id: String
    let imageData: Data
    let coverUpdatedAt: Date
}

nonisolated struct SyncBlobDownloadItem: Sendable {
    let kind: String
    let id: String
    let coverUpdatedAt: Date
}

nonisolated struct SyncUploadBatch: Sendable {
    let books: [UserBookSyncDto]
    let lists: [ListSyncDto]
    let sessions: [SessionSyncDto]
    let dailyLogs: [DailyLogSyncDto]
    let badgeUnlocks: [BadgeUnlockSyncDto]
    let blobUploads: [SyncBlobUploadItem]
}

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

    /// Builds a complete upload batch across books, lists, sessions, daily logs, badges, and cover blobs.
    func buildFullSyncBatch(
        deviceId: String,
        since: Date?,
        pendingDeletions: [PendingDeletion],
        uploadedBlobTimestamps: [String: Double]
    ) throws -> SyncUploadBatch {
        // 1. Books + book-cover blobs
        let books = try modelContext.fetch(FetchDescriptor<Book>())
        let bookTombstones = pendingDeletions.filter { $0.kind == .book }.map(\.id)
        let bookDtos = SyncReconciler.diffForUpload(
            localBooks: books.map { UserBookSyncDto(from: $0) },
            since: since,
            tombstoneIds: bookTombstones
        )

        var blobUploads: [SyncBlobUploadItem] = []
        for book in books {
            guard let data = book.coverImageData, !data.isEmpty else { continue }
            let coverAt = book.coverUpdatedAt ?? book.updatedAt
            let blobKey = "book-cover:\(book.id.uuidString)"
            let lastUploaded = uploadedBlobTimestamps[blobKey] ?? 0
            if coverAt.timeIntervalSince1970 > lastUploaded + 0.5 {
                blobUploads.append(SyncBlobUploadItem(
                    kind: "book-cover",
                    id: book.id.uuidString,
                    imageData: data,
                    coverUpdatedAt: coverAt
                ))
            }
        }

        // 2. Lists + list-cover blobs
        let lists = try modelContext.fetch(FetchDescriptor<LibraryList>())
        var listDtos = lists
            .filter { since == nil || $0.updatedAt > since! }
            .map { ListSyncDto(from: $0) }
        for del in pendingDeletions where del.kind == .list {
            if let uuid = UUID(uuidString: del.id) {
                listDtos.append(ListSyncDto.tombstone(id: uuid, updatedAt: del.deletedAt))
            }
        }
        for list in lists {
            guard let data = list.coverImageData, !data.isEmpty else { continue }
            let coverAt = list.coverUpdatedAt ?? list.updatedAt
            let blobKey = "list-cover:\(list.id.uuidString)"
            let lastUploaded = uploadedBlobTimestamps[blobKey] ?? 0
            if coverAt.timeIntervalSince1970 > lastUploaded + 0.5 {
                blobUploads.append(SyncBlobUploadItem(
                    kind: "list-cover",
                    id: list.id.uuidString,
                    imageData: data,
                    coverUpdatedAt: coverAt
                ))
            }
        }

        // 3. Reading Sessions
        let sessions = try modelContext.fetch(FetchDescriptor<ReadingSession>())
        var sessionDtos = sessions
            .filter { since == nil || $0.updatedAt > since! }
            .map { SessionSyncDto(from: $0) }
        for del in pendingDeletions where del.kind == .session {
            if let uuid = UUID(uuidString: del.id) {
                sessionDtos.append(SessionSyncDto.tombstone(id: uuid, updatedAt: del.deletedAt))
            }
        }

        // 4. Daily Reading Logs (stamp empty sourceDeviceId on legacy rows)
        let dailyLogs = try modelContext.fetch(FetchDescriptor<DailyReadingLog>())
        var migratedLogDevice = false
        for log in dailyLogs where log.sourceDeviceId.isEmpty {
            log.sourceDeviceId = deviceId
            migratedLogDevice = true
        }
        if migratedLogDevice {
            try? modelContext.save()
        }
        let dailyLogDtos = dailyLogs
            .filter { since == nil || $0.updatedAt > since! }
            .map { DailyLogSyncDto(from: $0, fallbackDeviceId: deviceId) }

        // 5. Badge Unlocks
        let badgeUnlocks = try modelContext.fetch(FetchDescriptor<BadgeUnlock>())
        let badgeDtos = badgeUnlocks
            .filter { since == nil || $0.updatedAt > since! }
            .map { BadgeUnlockSyncDto(from: $0) }

        return SyncUploadBatch(
            books: bookDtos,
            lists: listDtos,
            sessions: sessionDtos,
            dailyLogs: dailyLogDtos,
            badgeUnlocks: badgeDtos,
            blobUploads: blobUploads
        )
    }

    /// Reconciles all server sync entity types into SwiftData and returns cover blobs that need downloading.
    func reconcileFullSyncResponse(_ response: SyncResponsePayload) throws -> [SyncBlobDownloadItem] {
        var blobDownloads: [SyncBlobDownloadItem] = []

        // 1. Books (LWW)
        if !response.serverChanges.isEmpty {
            _ = try reconcileServerChanges(response.serverChanges)
        }

        // Check which server books have newer covers than local
        let allBooks = try modelContext.fetch(FetchDescriptor<Book>())
        let bookById = Dictionary(allBooks.map { ($0.id.uuidString, $0) }, uniquingKeysWith: { $0.updatedAt >= $1.updatedAt ? $0 : $1 })
        for dto in response.serverChanges where !dto.isDeleted {
            guard let serverCoverAt = dto.coverUpdatedAt,
                  let local = bookById[dto.id] else { continue }
            let localCoverAt = local.coverUpdatedAt ?? .distantPast
            if local.coverImageData == nil || serverCoverAt > localCoverAt {
                blobDownloads.append(SyncBlobDownloadItem(kind: "book-cover", id: dto.id, coverUpdatedAt: serverCoverAt))
            }
        }

        var mutated = false

        // 2. Lists (LWW + resolve bookIds against local books)
        if !response.serverLists.isEmpty {
            let localLists = try modelContext.fetch(FetchDescriptor<LibraryList>())
            var listMap = Dictionary(localLists.map { ($0.id.uuidString, $0) }, uniquingKeysWith: { $0.updatedAt >= $1.updatedAt ? $0 : $1 })

            for dto in response.serverLists {
                guard let uuid = UUID(uuidString: dto.id) else { continue }
                if let local = listMap[dto.id] {
                    if dto.isDeleted {
                        modelContext.delete(local)
                        listMap.removeValue(forKey: dto.id)
                        mutated = true
                    } else if dto.updatedAt > local.updatedAt {
                        let oldCoverAt = local.coverUpdatedAt ?? .distantPast
                        local.name = dto.name
                        local.createdDate = dto.createdDate
                        local.sortOrder = dto.sortOrder
                        if let sym = dto.symbolName { local.symbolName = sym }
                        local.hexColor = dto.hexColor
                        let orderedIds = dto.bookIds.compactMap(UUID.init(uuidString:))
                        local.bookOrder = orderedIds
                        local.books = orderedIds.compactMap { bookById[$0.uuidString] }
                        local.coverUpdatedAt = dto.coverUpdatedAt
                        local.updatedAt = dto.updatedAt
                        mutated = true
                        if let serverCoverAt = dto.coverUpdatedAt, local.coverImageData == nil || serverCoverAt > oldCoverAt {
                            blobDownloads.append(SyncBlobDownloadItem(kind: "list-cover", id: dto.id, coverUpdatedAt: serverCoverAt))
                        }
                    }
                } else if !dto.isDeleted {
                    let orderedIds = dto.bookIds.compactMap(UUID.init(uuidString:))
                    let newList = LibraryList(
                        id: uuid,
                        name: dto.name,
                        symbolName: dto.symbolName ?? "list.bullet.circle.fill",
                        createdDate: dto.createdDate,
                        bookOrder: orderedIds,
                        updatedAt: dto.updatedAt,
                        coverUpdatedAt: dto.coverUpdatedAt
                    )
                    newList.sortOrder = dto.sortOrder
                    newList.hexColor = dto.hexColor
                    newList.books = orderedIds.compactMap { bookById[$0.uuidString] }
                    modelContext.insert(newList)
                    listMap[dto.id] = newList
                    mutated = true
                    if let serverCoverAt = dto.coverUpdatedAt {
                        blobDownloads.append(SyncBlobDownloadItem(kind: "list-cover", id: dto.id, coverUpdatedAt: serverCoverAt))
                    }
                }
            }
        }

        // 3. Reading Sessions (LWW)
        if !response.serverSessions.isEmpty {
            let localSessions = try modelContext.fetch(FetchDescriptor<ReadingSession>())
            var sessionMap = Dictionary(localSessions.map { ($0.id.uuidString, $0) }, uniquingKeysWith: { $0.updatedAt >= $1.updatedAt ? $0 : $1 })

            for dto in response.serverSessions {
                guard let uuid = UUID(uuidString: dto.id) else { continue }
                let linkedBook = dto.bookId.flatMap { bookById[$0] }
                if let local = sessionMap[dto.id] {
                    if dto.isDeleted {
                        modelContext.delete(local)
                        sessionMap.removeValue(forKey: dto.id)
                        mutated = true
                    } else if dto.updatedAt > local.updatedAt {
                        local.date = dto.date
                        local.durationSeconds = TimeInterval(dto.durationSeconds)
                        local.startPage = dto.startPage
                        local.endPage = dto.endPage
                        local.notes = dto.notes
                        local.book = linkedBook
                        local.updatedAt = dto.updatedAt
                        mutated = true
                    }
                } else if !dto.isDeleted {
                    let newSession = ReadingSession(
                        id: uuid,
                        date: dto.date,
                        durationSeconds: TimeInterval(dto.durationSeconds),
                        startPage: dto.startPage,
                        endPage: dto.endPage,
                        notes: dto.notes,
                        book: linkedBook,
                        updatedAt: dto.updatedAt
                    )
                    modelContext.insert(newSession)
                    sessionMap[dto.id] = newSession
                    mutated = true
                }
            }
        }

        // 4. Daily Reading Logs (LWW per (day, sourceDeviceId))
        if !response.serverDailyLogs.isEmpty {
            let calendar = Calendar.current
            let localLogs = try modelContext.fetch(FetchDescriptor<DailyReadingLog>())
            var logMap: [String: DailyReadingLog] = [:]
            for log in localLogs {
                let key = "\(Int(calendar.startOfDay(for: log.day).timeIntervalSince1970))|\(log.sourceDeviceId)"
                logMap[key] = log
            }

            for dto in response.serverDailyLogs {
                guard let parsedDay = dto.parsedDay() else { continue }
                let dayStart = calendar.startOfDay(for: parsedDay)
                let key = "\(Int(dayStart.timeIntervalSince1970))|\(dto.sourceDeviceId)"
                if let local = logMap[key] {
                    if dto.updatedAt > local.updatedAt {
                        local.pagesRead = dto.pagesRead
                        local.minutesRead = dto.minutesRead
                        local.updatedAt = dto.updatedAt
                        mutated = true
                    }
                } else {
                    let newLog = DailyReadingLog(
                        day: dayStart,
                        sourceDeviceId: dto.sourceDeviceId,
                        pagesRead: dto.pagesRead,
                        minutesRead: dto.minutesRead,
                        updatedAt: dto.updatedAt
                    )
                    modelContext.insert(newLog)
                    logMap[key] = newLog
                    mutated = true
                }
            }
        }

        // 5. Badge Unlocks (earliest unlockedAt wins)
        if !response.serverBadgeUnlocks.isEmpty {
            let localBadges = try modelContext.fetch(FetchDescriptor<BadgeUnlock>())
            var badgeMap = Dictionary(localBadges.map { ($0.badgeId, $0) }, uniquingKeysWith: { $0.unlockedAt <= $1.unlockedAt ? $0 : $1 })

            for dto in response.serverBadgeUnlocks {
                if let local = badgeMap[dto.badgeId] {
                    if dto.unlockedAt < local.unlockedAt {
                        local.unlockedAt = dto.unlockedAt
                        local.updatedAt = max(local.updatedAt, dto.updatedAt)
                        mutated = true
                    }
                } else {
                    let newUnlock = BadgeUnlock(
                        badgeId: dto.badgeId,
                        unlockedAt: dto.unlockedAt,
                        updatedAt: dto.updatedAt
                    )
                    modelContext.insert(newUnlock)
                    badgeMap[dto.badgeId] = newUnlock
                    mutated = true
                }
            }
        }

        if mutated {
            try modelContext.save()
        }

        return blobDownloads
    }

    /// Saves a downloaded cover blob onto the matching Book or LibraryList.
    func applyDownloadedBlob(kind: String, id: String, data: Data, coverUpdatedAt: Date) throws {
        guard let uuid = UUID(uuidString: id) else { return }
        if kind == "book-cover" {
            let descriptor = FetchDescriptor<Book>(predicate: #Predicate<Book> { $0.id == uuid })
            if let book = try modelContext.fetch(descriptor).first {
                book.coverImageData = data
                book.coverUpdatedAt = coverUpdatedAt
                try modelContext.save()
            }
        } else if kind == "list-cover" {
            let descriptor = FetchDescriptor<LibraryList>(predicate: #Predicate<LibraryList> { $0.id == uuid })
            if let list = try modelContext.fetch(descriptor).first {
                list.coverImageData = data
                list.coverUpdatedAt = coverUpdatedAt
                try modelContext.save()
            }
        }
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
