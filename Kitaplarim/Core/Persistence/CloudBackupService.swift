//
//  CloudBackupService.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.08.2026.
//

import Foundation
import CloudKit
import SwiftData

// MARK: - Portable Backup Model
nonisolated struct KitaplarimBackupData: Codable, Sendable {
    let version: String
    let backupDate: Date
    let deviceName: String
    let books: [BookBackupItem]
    let lists: [ListBackupItem]

    struct BookBackupItem: Codable, Sendable {
        let id: UUID
        let title: String
        let authors: [String]
        let isbn: String?
        let pageCount: Int?
        let publisher: String?
        let publishedDate: String?
        let descriptionText: String?
        let genre: String?
        let categories: [String]?
        let tags: [String]?
        let translators: [String]?
        let series: String?
        let seriesNumber: String?
        let languages: [String]?
        let publicationPlace: String?
        let originalPublishedDate: String?
        let purchaseDate: Date?
        let purchasePrice: Double?
        let purchaseCurrency: String?
        let statusRaw: String
        let addedDate: Date
        let finishedDate: Date?
        let rating: Int?
        let personalNotes: String?
        let currentPage: Int?
        let quotes: [QuoteBackupItem]?
        let sessions: [SessionBackupItem]?
        let listNames: [String]?
        let thumbnailURL: String?
        let coverImageBase64: String?
    }

    struct QuoteBackupItem: Codable, Sendable {
        let id: UUID
        let text: String
        let pageNumber: Int?
        let dateAdded: Date
        let note: String?
    }

    struct SessionBackupItem: Codable, Sendable {
        let id: UUID
        let date: Date
        let durationSeconds: Double
        let startPage: Int
        let endPage: Int
        let notes: String?
    }

    struct ListBackupItem: Codable, Sendable {
        let id: UUID
        let name: String
        let symbolName: String
        let hexColor: String?
        let createdDate: Date
    }
}

// MARK: - iCloud Account Status Enum
enum ICloudAccountStatus {
    case available
    case noAccount
    case restricted
    case couldNotDetermine
}

// MARK: - Cloud Backup Service
@MainActor
final class CloudBackupService {
    static let shared = CloudBackupService()

    private let fileManager = FileManager.default
    private let backupDirectoryName = "Kitaplarim_Backups"

    private init() {}

    // MARK: - Safe iCloud Status Check
    func checkAccountStatus() -> ICloudAccountStatus {
        if fileManager.ubiquityIdentityToken != nil {
            return .available
        } else {
            return .noAccount
        }
    }

    // MARK: - Local & iCloud Backup Directory
    var localBackupFolderURL: URL {
        let documents = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let folder = documents.appendingPathComponent(backupDirectoryName, isDirectory: true)
        if !fileManager.fileExists(atPath: folder.path) {
            try? fileManager.createDirectory(at: folder, withIntermediateDirectories: true)
        }
        return folder
    }

    /// iCloud Drive container declared in the entitlements and Info.plist (NSUbiquitousContainers).
    nonisolated static let iCloudContainerIdentifier = "iCloud.com.omerkose.Kitaplarim"

    /// Resolves `iCloud Drive/Kitaplarım/Backups`. `url(forUbiquityContainerIdentifier:)` can block,
    /// so it is resolved off the main actor; returns nil when iCloud Drive is unavailable.
    nonisolated static func resolveICloudDriveFolderURL() async -> URL? {
        await Task.detached(priority: .utility) { () -> URL? in
            let fm = FileManager.default
            guard let containerURL = fm.url(forUbiquityContainerIdentifier: iCloudContainerIdentifier) else {
                return nil
            }
            let backupsURL = containerURL
                .appendingPathComponent("Documents", isDirectory: true)
                .appendingPathComponent("Backups", isDirectory: true)
            if !fm.fileExists(atPath: backupsURL.path) {
                try? fm.createDirectory(at: backupsURL, withIntermediateDirectories: true)
            }
            return backupsURL
        }.value
    }

    // MARK: - Create Backup (Background via @ModelActor)
    func createBackup(container: ModelContainer? = nil) async throws -> URL {
        let targetContainer = container ?? AppModelContainer.shared
        let store = LibraryBackgroundStore(modelContainer: targetContainer)
        return try await store.createBackup(
            localFolderURL: localBackupFolderURL,
            iCloudFolderURL: await Self.resolveICloudDriveFolderURL()
        )
    }

    // MARK: - Restore Backup
    // MARK: - Restore Backup (Background via @ModelActor)
    func restoreBackup(from fileURL: URL, container: ModelContainer? = nil) async throws -> (booksAdded: Int, listsAdded: Int) {
        let hasAccess = fileURL.startAccessingSecurityScopedResource()
        defer {
            if hasAccess {
                fileURL.stopAccessingSecurityScopedResource()
            }
        }
        let data = try Data(contentsOf: fileURL)
        let targetContainer = container ?? AppModelContainer.shared
        let store = LibraryBackgroundStore(modelContainer: targetContainer)
        return try await store.restoreBackup(from: data)
    }

    func restoreBackup(from fileURL: URL, modelContext: ModelContext) throws -> (booksAdded: Int, listsAdded: Int) {
        guard fileURL.startAccessingSecurityScopedResource() else {
            // Might not be security scoped if local
            return try performRestore(from: fileURL, modelContext: modelContext)
        }
        defer { fileURL.stopAccessingSecurityScopedResource() }
        return try performRestore(from: fileURL, modelContext: modelContext)
    }

    private func performRestore(from fileURL: URL, modelContext: ModelContext) throws -> (booksAdded: Int, listsAdded: Int) {
        let data = try Data(contentsOf: fileURL)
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

    // MARK: - List Existing Local Backups
    func listLocalBackups() -> [URL] {
        let contents = (try? fileManager.contentsOfDirectory(at: localBackupFolderURL, includingPropertiesForKeys: [.contentModificationDateKey], options: .skipsHiddenFiles)) ?? []
        return contents.filter { $0.pathExtension == "kitaplarim" || $0.pathExtension == "json" }
            .sorted(by: {
                let date1 = (try? $0.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? Date.distantPast
                let date2 = (try? $1.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? Date.distantPast
                return date1 > date2
            })
    }

    // MARK: - Delete Backup
    func deleteBackup(at url: URL) throws {
        if fileManager.fileExists(atPath: url.path) {
            try fileManager.removeItem(at: url)
        }
        // Remove the iCloud Drive copy off the main actor (container lookup can block).
        let filename = url.lastPathComponent
        Task.detached(priority: .utility) {
            guard let folder = await Self.resolveICloudDriveFolderURL() else { return }
            let iCloudURL = folder.appendingPathComponent(filename)
            if FileManager.default.fileExists(atPath: iCloudURL.path) {
                try? FileManager.default.removeItem(at: iCloudURL)
            }
        }
    }

    func deleteAllBackups() throws {
        for url in listLocalBackups() {
            try deleteBackup(at: url)
        }
    }

    // MARK: - Automatic Backup
    /// Backs up at most once a day when "Otomatik Yedekleme" is on (default on) and keeps the 10 newest backups.
    func performAutoBackupIfNeeded() async {
        let defaults = UserDefaults.standard
        let enabled = defaults.object(forKey: "autoCloudBackupEnabled") as? Bool ?? true
        guard enabled, !isAutoBackupRunning else { return }
        let last = defaults.double(forKey: "lastSuccessfulBackupTimestamp")
        guard Date().timeIntervalSince1970 - last > 24 * 60 * 60 else { return }

        isAutoBackupRunning = true
        defer { isAutoBackupRunning = false }
        do {
            _ = try await createBackup()
            for old in listLocalBackups().dropFirst(Self.maxKeptBackups) {
                try? deleteBackup(at: old)
            }
        } catch {
            AppLog.persistence.error("Automatic backup failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    private static let maxKeptBackups = 10
    private var isAutoBackupRunning = false
}
