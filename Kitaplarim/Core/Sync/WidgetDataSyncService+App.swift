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
#if canImport(ActivityKit)
import ActivityKit
#endif

extension WidgetDataSyncService {

    /// Syncs SwiftData books state to the shared widget payload with file-based cover caching
    @MainActor
    func sync(
        books: [Book],
        goalsYear: Int = Calendar.current.component(.year, from: Date()),
        goalTarget: Int = UserDefaults.standard.integer(forKey: "readingGoal_\(Calendar.current.component(.year, from: Date()))")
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
        goalsYear: Int = Calendar.current.component(.year, from: Date()),
        goalTarget: Int = UserDefaults.standard.integer(forKey: "readingGoal_\(Calendar.current.component(.year, from: Date()))")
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
        let defaults = userDefaults

        // Apply any un-reconciled widget page updates BEFORE building the payload so app sync never clobbers widget buttons
        if var pending = defaults.dictionary(forKey: Self.pendingWidgetPagesKey) as? [String: Int], !pending.isEmpty {
            for (bookIdStr, targetPage) in pending {
                if let matched = books.first(where: { $0.id.uuidString == bookIdStr }) {
                    if targetPage != (matched.currentPage ?? 0) {
                        matched.setProgress(to: targetPage)
                    }
                    pending.removeValue(forKey: bookIdStr)
                }
            }
            defaults.set(pending, forKey: Self.pendingWidgetPagesKey)
        }

        let activeBookId = defaults.string(forKey: Self.lastReadBookIdKey)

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
        let defaults = userDefaults
        guard let data = defaults.data(forKey: Self.storageKey),
              let payload = try? JSONDecoder().decode(WidgetSharedPayload.self, from: data) else {
            return
        }
        var updatedReading = payload.currentlyReading
        guard let idx = updatedReading.firstIndex(where: { $0.id == bookId }) else { return }
        let item = updatedReading[idx]
        updatedReading[idx] = CurrentlyReadingWidgetData(
            id: item.id,
            title: item.title,
            author: item.author,
            currentPage: item.currentPage,
            totalPages: item.totalPages,
            coverImageData: item.coverImageData,
            coverFilename: filename,
            genre: item.genre
        )
        savePayload(WidgetSharedPayload(
            currentlyReading: updatedReading,
            goal: payload.goal,
            quotes: payload.quotes,
            lastUpdated: Date()
        ))
    }

    /// Reconciles widget page updates back to SwiftData books when the app is active or notified
    @MainActor
    func reconcileFromWidget(books: [Book], context: ModelContext? = nil) {
        let defaults = userDefaults
        var pending = (defaults.dictionary(forKey: Self.pendingWidgetPagesKey) as? [String: Int]) ?? [:]
        let payload = loadPayload()
        var didChange = false

        for (bookIdStr, targetPage) in pending {
            if let matched = books.first(where: { $0.id.uuidString == bookIdStr }) {
                if targetPage != (matched.currentPage ?? 0) {
                    matched.setProgress(to: targetPage)
                    didChange = true
                    #if canImport(ActivityKit)
                    if #available(iOS 16.1, *) {
                        ReadingLiveActivityService.shared.syncCurrentPageIfMatching(bookId: matched.id, currentPage: targetPage)
                    }
                    #endif
                }
                pending.removeValue(forKey: bookIdStr)
            }
        }

        if !pending.isEmpty || defaults.object(forKey: Self.pendingWidgetPagesKey) != nil {
            defaults.set(pending, forKey: Self.pendingWidgetPagesKey)
        }

        for widgetBook in payload.currentlyReading {
            if let matched = books.first(where: { $0.id == widgetBook.id }) {
                if widgetBook.currentPage > (matched.currentPage ?? 0) {
                    matched.setProgress(to: widgetBook.currentPage)
                    didChange = true
                    #if canImport(ActivityKit)
                    if #available(iOS 16.1, *) {
                        ReadingLiveActivityService.shared.syncCurrentPageIfMatching(bookId: matched.id, currentPage: widgetBook.currentPage)
                    }
                    #endif
                }
            }
        }

        if didChange {
            try? context?.save()
            let year = Calendar.current.component(.year, from: Date())
            let target = UserDefaults.standard.integer(forKey: "readingGoal_\(year)")
            performSync(books: books, goalsYear: year, goalTarget: target > 0 ? target : 20)
        }
    }
}
