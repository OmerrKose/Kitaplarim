//
//  BookGenreMigrationService.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 26.10.2026.
//

import Foundation
import SwiftData

@MainActor
final class BookGenreMigrationService {
    static let shared = BookGenreMigrationService()

    static let migrationKey = "has_migrated_book_genres_v1"
    private var isMigrating = false

    private init() {}

    /// One-time app launch migration check. If not yet migrated, verifies server reachability,
    /// normalizes local book genres/categories via the backend and saves them to SwiftData.
    func migrateIfNeeded(books: [Book], context: ModelContext) {
        guard !UserDefaults.standard.bool(forKey: Self.migrationKey) else { return }
        guard !isMigrating else { return }

        Task { @MainActor in
            await performMigration(books: books, context: context)
        }
    }

    private func performMigration(books: [Book], context: ModelContext) async {
        guard !UserDefaults.standard.bool(forKey: Self.migrationKey) else { return }
        guard !isMigrating else { return }
        isMigrating = true
        defer { isMigrating = false }

        // Check if server is reachable first. Retry on next launch if unreachable.
        let issue = await LibrarySyncService.shared.checkConnectivityAndServer()
        guard issue == nil else {
            #if DEBUG
            print("ℹ️ [BookGenreMigrationService] Server unreachable (\(String(describing: issue))). Will retry on next launch.")
            #endif
            return
        }

        // Collect distinct raw genre/category strings across all local books
        var distinctRawGenres = Set<String>()
        for book in books {
            if let cats = book.categories {
                for c in cats {
                    let trimmed = c.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !trimmed.isEmpty { distinctRawGenres.insert(trimmed) }
                }
            }
            if let g = book.genre {
                let trimmed = g.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty { distinctRawGenres.insert(trimmed) }
            }
        }

        guard !distinctRawGenres.isEmpty else {
            #if DEBUG
            print("ℹ️ [BookGenreMigrationService] No local genres found. Marking migration complete.")
            #endif
            UserDefaults.standard.set(true, forKey: Self.migrationKey)
            return
        }

        do {
            #if DEBUG
            print("🚀 [BookGenreMigrationService] Normalizing \(distinctRawGenres.count) unique genres via backend...")
            #endif

            let api = BackendBookAPI()
            let normalizedMap = try await api.normalizeGenres(Array(distinctRawGenres))

            var mutatedCount = 0

            for book in books {
                var rawCats: [String] = []
                if let cats = book.categories {
                    rawCats.append(contentsOf: cats)
                }
                if let g = book.genre, !rawCats.contains(g) {
                    rawCats.append(g)
                }

                guard !rawCats.isEmpty else { continue }

                var updatedCategories: [String] = []
                var seen = Set<String>()

                for raw in rawCats {
                    let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
                    if let mapped = normalizedMap[trimmed], let valid = mapped, !valid.isEmpty {
                        if seen.insert(valid).inserted {
                            updatedCategories.append(valid)
                        }
                    }
                }

                let newCategories: [String]? = updatedCategories.isEmpty ? nil : updatedCategories
                let newGenre: String? = updatedCategories.first

                // Genre fields are not part of UserBookSyncDto, so updatedAt is left untouched:
                // bumping it would make stale local progress win over newer remote changes.
                if book.categories != newCategories || book.genre != newGenre {
                    book.categories = newCategories
                    book.genre = newGenre
                    mutatedCount += 1
                }
            }

            if mutatedCount > 0 {
                try context.save()
                #if DEBUG
                print("💾 [BookGenreMigrationService] Saved \(mutatedCount) migrated books in SwiftData.")
                #endif
            }

            UserDefaults.standard.set(true, forKey: Self.migrationKey)
            #if DEBUG
            print("✅ [BookGenreMigrationService] Genre migration completed successfully.")
            #endif
        } catch {
            #if DEBUG
            print("⚠️ [BookGenreMigrationService] Migration failed: \(error.localizedDescription). Will retry on next launch.")
            #endif
        }
    }
}
