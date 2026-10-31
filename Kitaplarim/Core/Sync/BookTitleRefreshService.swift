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

    static let refreshKey = "has_refreshed_book_titles_v1"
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

        // Filter local books that have a valid ISBN and a pure-ASCII title
        let candidates = books.filter { book in
            guard let isbn = book.isbn, !isbn.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                return false
            }
            let trimmedTitle = book.title.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmedTitle.isEmpty else { return false }
            return trimmedTitle.allSatisfy { $0.isASCII }
        }

        guard !candidates.isEmpty else {
            AppLog.sync.info("No candidate books with ASCII title and ISBN found. Marking refresh complete.")
            UserDefaults.standard.set(true, forKey: Self.refreshKey)
            return
        }

        AppLog.sync.debug("Checking \(candidates.count, privacy: .public) ASCII candidate books against catalog...")

        let api = BackendBookAPI()
        var mutatedCount = 0
        var hasError = false

        for book in candidates {
            guard let rawIsbn = book.isbn else { continue }
            let cleanIsbn = rawIsbn.trimmingCharacters(in: .whitespacesAndNewlines)
                .replacingOccurrences(of: "-", with: "")
            guard !cleanIsbn.isEmpty else { continue }

            do {
                if let remote = try await api.searchByISBN(isbn: cleanIsbn) {
                    let remoteTitle = remote.title.trimmingCharacters(in: .whitespacesAndNewlines)
                    let localTitle = book.title.trimmingCharacters(in: .whitespacesAndNewlines)

                    if !remoteTitle.isEmpty && remoteTitle != localTitle {
                        // Replace ONLY if the Turkish-folded forms match
                        // (ensures user-edited titles are never overwritten)
                        if Self.foldTurkish(remoteTitle) == Self.foldTurkish(localTitle) {
                            AppLog.sync.debug("Updating title: '\(localTitle)' → '\(remoteTitle)'")
                            // Do not touch updatedAt to avoid sync timestamp conflicts
                            book.title = remoteTitle
                            mutatedCount += 1
                        }
                    }
                }
            } catch {
                AppLog.sync.error("Failed to lookup ISBN \(cleanIsbn, privacy: .public): \(error.localizedDescription, privacy: .public)")
                hasError = true
            }

            // Small sequential throttle delay between network requests (50ms)
            try? await Task.sleep(nanoseconds: 50_000_000)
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

    /// Folds Turkish characters (ç→c, ğ→g, ı/i/İ/I→i, ö→o, ş→s, ü→u) and lowercases the string.
    static func foldTurkish(_ string: String) -> String {
        var result = ""
        result.reserveCapacity(string.count)
        for char in string {
            switch char {
            case "ç", "Ç":
                result.append("c")
            case "ğ", "Ğ":
                result.append("g")
            case "ı", "I", "i", "İ":
                result.append("i")
            case "ö", "Ö":
                result.append("o")
            case "ş", "Ş":
                result.append("s")
            case "ü", "Ü":
                result.append("u")
            default:
                for lower in char.lowercased() {
                    result.append(lower)
                }
            }
        }
        return result
    }
}
