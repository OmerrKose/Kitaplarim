//
//  CloudBackupService.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.08.2026.
//

import Foundation
import SwiftData

nonisolated struct LocalBackup: Identifiable, Hashable, Sendable {
    let url: URL
    let modifiedAt: Date

    var id: URL { url }
}

// MARK: - Cloud Backup Service
@MainActor
final class CloudBackupService {
    static let shared = CloudBackupService()

    private let fileManager = FileManager.default
    let localBackupFolderURL: URL

    private init() {
        let fileManager = FileManager.default
        let documents = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        localBackupFolderURL = documents.appendingPathComponent("Kitaplarim_Backups", isDirectory: true)
        try? fileManager.createDirectory(at: localBackupFolderURL, withIntermediateDirectories: true)
        // L5 (Seçenek A): keep backups accessible in Files app while encrypting at rest when locked.
        try? fileManager.setAttributes([.protectionKey: FileProtectionType.complete], ofItemAtPath: localBackupFolderURL.path)
    }

    // MARK: - Create Backup (Background via @ModelActor)
    func createBackup(container: ModelContainer? = nil) async throws -> URL {
        let targetContainer = container ?? AppModelContainer.shared
        let store = LibraryBackgroundStore(modelContainer: targetContainer)
        let url = try await store.createBackup(localFolderURL: localBackupFolderURL)
        try? fileManager.setAttributes([.protectionKey: FileProtectionType.complete], ofItemAtPath: url.path)
        return url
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
    /// Local backups, newest first.
    func listLocalBackups() -> [LocalBackup] {
        fileManager.files(in: localBackupFolderURL, extensions: ["kitaplarim", "json"])
            .map { LocalBackup(url: $0.url, modifiedAt: $0.modified) }
    }

    // MARK: - Most Recent Backup Date
    func mostRecentBackupDate() -> Date? {
        listLocalBackups().first?.modifiedAt
    }

    // MARK: - Delete Backup
    func deleteBackup(at url: URL) throws {
        if fileManager.fileExists(atPath: url.path) {
            try fileManager.removeItem(at: url)
        }
    }

    func deleteAllBackups() throws {
        for backup in listLocalBackups() {
            try deleteBackup(at: backup.url)
        }
    }

    // MARK: - Automatic Backup
    /// Backs up at most once a day when "Otomatik Yedekleme" is on (default on) and keeps the 10 newest backups.
    func performAutoBackupIfNeeded() async {
        let defaults = UserDefaults.standard
        let enabled = defaults.object(forKey: "autoCloudBackupEnabled") as? Bool ?? true
        guard enabled, !isAutoBackupRunning else { return }
        let existing = listLocalBackups()
        if let last = existing.first?.modifiedAt {
            guard Date().timeIntervalSince(last) > 24 * 60 * 60 else { return }
        }
        defaults.removeObject(forKey: "lastSuccessfulBackupTimestamp")

        isAutoBackupRunning = true
        defer { isAutoBackupRunning = false }
        do {
            _ = try await createBackup()
            // The new backup is the newest file, so keep one fewer of the previously listed ones.
            for old in existing.dropFirst(Self.maxKeptBackups - 1) {
                try? deleteBackup(at: old.url)
            }
        } catch {
            AppLog.persistence.error("Automatic backup failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    private static let maxKeptBackups = 10
    private var isAutoBackupRunning = false
}
