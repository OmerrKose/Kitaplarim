//
//  BookTitleRefreshService.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 26.10.2026.
//

import Foundation
import SwiftData

@MainActor
final class BookTitleRefreshService {
    static let shared = BookTitleRefreshService()

    static let refreshKey = "has_refreshed_book_titles_v2"
    private var isRefreshing = false

    private init() {}

    /// One-time app launch title refresh check. If not yet completed, verifies server reachability,
    /// queries the backend catalog for ASCII-only Turkish books, and restores diacritics in local titles
    /// without bumping `updatedAt`.
    func refreshIfNeeded(books: [Book], context: ModelContext) {
        guard !UserDefaults.standard.bool(forKey: Self.refreshKey) else { return }
        guard !isRefreshing else { return }

        Task { @MainActor in
            await performRefresh(books: books, context: context)
        }
    }

    private func performRefresh(books: [Book], context: ModelContext) async {
        guard !UserDefaults.standard.bool(forKey: Self.refreshKey) else { return }
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }

        // Check if server is reachable first. Retry on next launch if unreachable.
        let issue = await LibrarySyncService.shared.checkConnectivityAndServer()
        guard issue == nil else {
            AppLog.sync.info("Server unreachable (\(String(describing: issue), privacy: .public)). Will retry on next launch.")
            return
        }

        // Filter local books that have a valid ISBN and a pure-ASCII title or publisher
        let candidates = books.filter { book in
            guard let isbn = book.isbn, !isbn.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                return false
            }
            let trimmedTitle = book.title.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmedTitle.isEmpty else { return false }
            let asciiTitle = trimmedTitle.allSatisfy { $0.isASCII }
            let trimmedPub = book.publisher?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let asciiPublisher = !trimmedPub.isEmpty && trimmedPub.allSatisfy { $0.isASCII }
            return asciiTitle || asciiPublisher
        }

        guard !candidates.isEmpty else {
            AppLog.sync.info("No candidate books with ASCII title and ISBN found. Marking refresh complete.")
            UserDefaults.standard.set(true, forKey: Self.refreshKey)
            return
        }

        AppLog.sync.debug("Checking \(candidates.count, privacy: .public) ASCII candidate books against catalog via batch API...")

        let api = BackendBookAPI()
        var mutatedCount = 0
        var hasError = false
        let chunkSize = 500

        for i in stride(from: 0, to: candidates.count, by: chunkSize) {
            let chunk = Array(candidates[i..<min(i + chunkSize, candidates.count)])
            let items = chunk.map {
                TitleRefreshItem(id: $0.id.uuidString, isbn13: $0.isbn, title: $0.title, publisher: $0.publisher)
            }

            do {
                let results = try await api.batchRefreshTitles(items: items)
                let bookMap = Dictionary(uniqueKeysWithValues: chunk.map { ($0.id.uuidString, $0) })

                for res in results {
                    guard let book = bookMap[res.id] else { continue }
                    if book.title != res.title {
                        AppLog.sync.debug("Updating title: '\(book.title, privacy: .private)' → '\(res.title, privacy: .private)'")
                        // Do not touch updatedAt to avoid sync timestamp conflicts
                        book.title = res.title
                        mutatedCount += 1
                    }
                    if let newPublisher = res.publisher,
                       let currentPublisher = book.publisher,
                       currentPublisher != newPublisher,
                       currentPublisher.searchFolded == newPublisher.searchFolded {
                        AppLog.sync.debug("Updating publisher: '\(currentPublisher, privacy: .private)' → '\(newPublisher, privacy: .private)'")
                        book.publisher = newPublisher
                        mutatedCount += 1
                    }
                }
            } catch {
                AppLog.sync.error("Batch title refresh failed for chunk: \(error.localizedDescription, privacy: .public)")
                hasError = true
            }
        }

        if mutatedCount > 0 {
            do {
                try context.save()
                AppLog.persistence.debug("Saved \(mutatedCount, privacy: .public) refreshed book titles in SwiftData.")
            } catch {
                AppLog.persistence.error("Failed to save context: \(error.localizedDescription, privacy: .public)")
                hasError = true
            }
        }

        // Only mark migration complete if no requests failed, so failure triggers retry on next launch
        if !hasError {
            UserDefaults.standard.set(true, forKey: Self.refreshKey)
            AppLog.sync.info("Title refresh completed successfully.")
        } else {
            AppLog.sync.error("One or more requests failed. Will retry on next launch.")
        }
    }
}
