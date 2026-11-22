//
//  WidgetDataSyncService.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.08.2026.
//

import Foundation
import WidgetKit
import SwiftData
import UIKit
import ActivityKit

extension WidgetDataSyncService {

    /// Syncs SwiftData books state to the shared widget payload with file-based cover caching
    @MainActor
    func sync(
        books: [Book],
        goalsYear: Int = ReadingGoalStore.currentYear,
        goalTarget: Int = ReadingGoalStore.goal()
    ) {
        debounceSyncTask?.cancel()
        debounceSyncTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 300_000_000)
            guard !Task.isCancelled else { return }
            self.performSync(books: books, goalsYear: goalsYear, goalTarget: goalTarget)
        }
    }

    /// Convenience overload to fetch books from ModelContext and sync
    @MainActor
    func sync(context: ModelContext) {
        let books = (try? context.fetch(FetchDescriptor<Book>())) ?? []
        sync(books: books)
    }

    /// Immediately performs sync without debouncing, useful when backgrounding or starting a session
    @MainActor
    func syncImmediately(
        books: [Book],
        goalsYear: Int = ReadingGoalStore.currentYear,
        goalTarget: Int = ReadingGoalStore.goal()
    ) {
        debounceSyncTask?.cancel()
        performSync(books: books, goalsYear: goalsYear, goalTarget: goalTarget)
    }

    /// Convenience overload to fetch books from ModelContext and sync immediately
    @MainActor
    func syncImmediately(context: ModelContext) {
        let books = (try? context.fetch(FetchDescriptor<Book>())) ?? []
        syncImmediately(books: books)
    }

    @MainActor
    func performSync(books: [Book], goalsYear: Int, goalTarget: Int) {
        // Apply any un-reconciled widget page updates BEFORE building the payload so app sync never clobbers widget buttons
        applyPendingPages(to: books)

        let activeBookId = userDefaults.string(forKey: Self.lastReadBookIdKey)

        let payload = WidgetPayloadBuilder.buildPayload(
            books: books,
            goalsYear: goalsYear,
            goalTarget: goalTarget,
            activeBookId: activeBookId,
            coverCache: .shared,
            onAsyncCoverCached: { [weak self] bookId, filename in
                self?.attachCoverFilename(filename, for: bookId)
            }
        )

        savePayload(payload)
    }

    /// Directly attaches cover filename to the shared payload
    public func attachCoverFilename(_ filename: String, for bookId: UUID) {
        updateStoredReadingItem(bookId: bookId) { $0.coverFilename = filename }
    }

    /// Applies queued widget page taps to the matching books and drops them from the queue; returns the books whose progress changed.
    @MainActor
    @discardableResult
    private func applyPendingPages(to books: [Book]) -> [(book: Book, page: Int)] {
        let defaults = userDefaults
        guard var pending = defaults.dictionary(forKey: Self.pendingWidgetPagesKey) as? [String: Int], !pending.isEmpty else {
            return []
        }

        let booksByID = Dictionary(books.map { ($0.id.uuidString, $0) }, uniquingKeysWith: { first, _ in first })
        var changed: [(book: Book, page: Int)] = []
        for (bookIdStr, targetPage) in pending {
            guard let matched = booksByID[bookIdStr] else { continue }
            if targetPage != (matched.currentPage ?? 0) {
                matched.setProgress(to: targetPage)
                changed.append((matched, targetPage))
            }
            pending.removeValue(forKey: bookIdStr)
        }
        defaults.set(pending, forKey: Self.pendingWidgetPagesKey)
        return changed
    }

    /// Reconciles widget page updates back to SwiftData books when the app is active or notified
    @MainActor
    func reconcileFromWidget(books: [Book], context: ModelContext? = nil) {
        let payload = loadPayload()

        let appliedPending = applyPendingPages(to: books)
        var didChange = !appliedPending.isEmpty
        for (book, page) in appliedPending {
            ReadingLiveActivityService.shared.syncCurrentPageIfMatching(bookId: book.id, currentPage: page)
        }

        for widgetBook in payload.currentlyReading {
            if let matched = books.first(where: { $0.id == widgetBook.id }) {
                if widgetBook.currentPage > (matched.currentPage ?? 0) {
                    matched.setProgress(to: widgetBook.currentPage)
                    didChange = true
                    ReadingLiveActivityService.shared.syncCurrentPageIfMatching(bookId: matched.id, currentPage: widgetBook.currentPage)
                }
            }
        }

        if didChange {
            try? context?.save()
            performSync(books: books, goalsYear: ReadingGoalStore.currentYear, goalTarget: ReadingGoalStore.goal())
        }
    }
}
