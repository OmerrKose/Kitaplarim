//
//  CloudBackupService.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.08.2026.
//

import Foundation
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
        let bookOrder: [UUID]?

        init(
            id: UUID,
            name: String,
            symbolName: String,
            hexColor: String?,
            createdDate: Date,
            bookOrder: [UUID]? = nil
        ) {
            self.id = id
            self.name = name
            self.symbolName = symbolName
            self.hexColor = hexColor
            self.createdDate = createdDate
            self.bookOrder = bookOrder
        }
    }
}


// MARK: - Cloud Backup Service
@MainActor
final class CloudBackupService {
    static let shared = CloudBackupService()

    private let fileManager = FileManager.default
    private let backupDirectoryName = "Kitaplarim_Backups"

    private init() {}


// MARK: - Local Backup Directory
    var localBackupFolderURL: URL {
        let documents = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let folder = documents.appendingPathComponent(backupDirectoryName, isDirectory: true)
        if !fileManager.fileExists(atPath: folder.path) {
            try? fileManager.createDirectory(at: folder, withIntermediateDirectories: true)
        }
        return folder
    }

    // MARK: - Create Backup (Background via @ModelActor)
    func createBackup(container: ModelContainer? = nil) async throws -> URL {
        let targetContainer = container ?? AppModelContainer.shared
        let store = LibraryBackgroundStore(modelContainer: targetContainer)
        return try await store.createBackup(localFolderURL: localBackupFolderURL)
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
    // MARK: - Most Recent Backup Date
    func mostRecentBackupDate() -> Date? {
        guard let newest = listLocalBackups().first else { return nil }
        return (try? newest.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate
    }

    // MARK: - Delete Backup
    func deleteBackup(at url: URL) throws {
        if fileManager.fileExists(atPath: url.path) {
            try fileManager.removeItem(at: url)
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
        if let last = mostRecentBackupDate() {
            guard Date().timeIntervalSince(last) > 24 * 60 * 60 else { return }
        }
        defaults.removeObject(forKey: "lastSuccessfulBackupTimestamp")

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
