//
//  WidgetDataSyncService.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.08.2026.
//

import Foundation
import WidgetKit

final class WidgetDataSyncService: @unchecked Sendable {
    static let shared = WidgetDataSyncService()

    static let appGroupIdentifier = "group.com.omerkose.Kitaplarim"
    static let storageKey = "kitaplarim_widget_payload"
    static let lastReadBookIdKey = "kitaplarim_last_read_book_id"

    func markBookAsActiveRead(bookId: UUID) {
        userDefaults.set(bookId.uuidString, forKey: Self.lastReadBookIdKey)
    }
    static var sharedContainerURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier)
    }

    static var coversDirectoryURL: URL? {
        guard let container = sharedContainerURL else { return nil }
        let dir = container.appendingPathComponent("WidgetCovers", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    private var userDefaults: UserDefaults {
        UserDefaults(suiteName: Self.appGroupIdentifier) ?? UserDefaults.standard
    }

    private var debounceSyncTask: Task<Void, Never>?

    private init() {}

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
    @MainActor
    private func performSync(books: [Book], goalsYear: Int, goalTarget: Int) {
        let currentYear = goalsYear
        let targetGoal = goalTarget > 0 ? goalTarget : 20
        let activeBookId = userDefaults.string(forKey: Self.lastReadBookIdKey)

        // 1. Filter currently reading books (sorted by active read, then most recent activity)
        let readingBooks = books
            .filter { $0.status == .reading }
            .sorted { book1, book2 in
                if let activeBookId {
                    let is1Active = book1.id.uuidString == activeBookId
                    let is2Active = book2.id.uuidString == activeBookId
                    if is1Active != is2Active {
                        return is1Active
                    }
                }
                let date1 = book1.lastReadDate ?? book1.safeSessions.map { $0.date }.max() ?? book1.addedDate
                let date2 = book2.lastReadDate ?? book2.safeSessions.map { $0.date }.max() ?? book2.addedDate
                return date1 > date2
            }
        let coversDir = Self.coversDirectoryURL

        let readingDataList: [CurrentlyReadingWidgetData] = readingBooks.map { book in
            var filename: String? = nil
            if let coverData = book.coverImageData, let coversDir {
                let file = "cover_\(book.id.uuidString).jpg"
                let targetURL = coversDir.appendingPathComponent(file)
                if !FileManager.default.fileExists(atPath: targetURL.path) {
                    try? coverData.write(to: targetURL)
                }
                filename = file
            }

            return CurrentlyReadingWidgetData(
                id: book.id,
                title: book.title,
                author: book.authors.first ?? "Bilinmeyen Yazar",
                currentPage: book.currentPage ?? 0,
                totalPages: book.pageCount ?? 0,
                coverImageData: nil, // Omitting raw data from UserDefaults payload to keep it lean (<1KB)
                coverFilename: filename,
                genre: book.genre ?? book.categories?.first
            )
        }

        // 2. Compute goal statistics
        let finishedBooksThisYear = books.filter { book in
            guard book.status == .read, let finished = book.finishedDate else { return false }
            return Calendar.current.component(.year, from: finished) == currentYear
        }

        let totalPages = finishedBooksThisYear.reduce(0) { $0 + ($1.pageCount ?? 0) }

        let goalData = ReadingGoalWidgetData(
            targetYear: currentYear,
            goalCount: targetGoal,
            readCount: finishedBooksThisYear.count,
            totalPagesRead: totalPages,
            streakDays: calculateReadingStreak(books: books)
        )

        // 3. Collect quotes
        var allQuotes: [DailyQuoteWidgetData] = []
        for book in books {
            if let quotes = book.quotes {
                for q in quotes {
                    allQuotes.append(DailyQuoteWidgetData(
                        id: q.id,
                        text: q.text,
                        bookTitle: book.title,
                        author: book.authors.first ?? "",
                        pageNumber: q.pageNumber,
                        dateAdded: q.dateAdded
                    ))
                }
            }
        }

        let payload = WidgetSharedPayload(
            currentlyReading: readingDataList,
            goal: goalData,
            quotes: allQuotes,
            lastUpdated: Date()
        )

        savePayload(payload)
    }

    /// Saves payload to App Group UserDefaults and triggers widget reload
    func savePayload(_ payload: WidgetSharedPayload) {
        if let encoded = try? JSONEncoder().encode(payload) {
            userDefaults.set(encoded, forKey: Self.storageKey)
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    /// Loads the stored payload (fallback to placeholder if nil)
    func loadPayload() -> WidgetSharedPayload {
        let defaults = UserDefaults(suiteName: Self.appGroupIdentifier) ?? UserDefaults.standard
        guard let data = defaults.data(forKey: Self.storageKey),
              let payload = try? JSONDecoder().decode(WidgetSharedPayload.self, from: data) else {
            return .placeholder
        }

        let activeBookId = defaults.string(forKey: Self.lastReadBookIdKey)
        if let activeBookId, let index = payload.currentlyReading.firstIndex(where: { $0.id.uuidString == activeBookId }), index > 0 {
            var reordered = payload.currentlyReading
            let active = reordered.remove(at: index)
            reordered.insert(active, at: 0)
            return WidgetSharedPayload(
                currentlyReading: reordered,
                goal: payload.goal,
                quotes: payload.quotes,
                lastUpdated: payload.lastUpdated
            )
        }
        return payload
    }

    /// Directly increments progress for interactive AppIntent
    @MainActor
    func incrementPage(bookId: UUID, by delta: Int) {
        let defaults = UserDefaults(suiteName: Self.appGroupIdentifier) ?? UserDefaults.standard
        defaults.set(bookId.uuidString, forKey: Self.lastReadBookIdKey)
        guard let data = defaults.data(forKey: Self.storageKey),
              let payload = try? JSONDecoder().decode(WidgetSharedPayload.self, from: data) else {
            return
        }

        var updatedReading = payload.currentlyReading
        if let index = updatedReading.firstIndex(where: { $0.id == bookId }) {
            let item = updatedReading[index]
            let newPage = min(max(item.currentPage + delta, 0), item.totalPages > 0 ? item.totalPages : Int.max)
            updatedReading[index] = CurrentlyReadingWidgetData(
                id: item.id,
                title: item.title,
                author: item.author,
                currentPage: newPage,
                totalPages: item.totalPages,
                coverImageData: item.coverImageData,
                coverFilename: item.coverFilename,
                genre: item.genre
            )

            let newPayload = WidgetSharedPayload(
                currentlyReading: updatedReading,
                goal: payload.goal,
                quotes: payload.quotes,
                lastUpdated: Date()
            )

            if let encoded = try? JSONEncoder().encode(newPayload) {
                defaults.set(encoded, forKey: Self.storageKey)
                WidgetCenter.shared.reloadAllTimelines()
            }
        }
    }

    /// Reconciles widget page updates back to SwiftData books when the app becomes active
    @MainActor
    func reconcileFromWidget(books: [Book]) {
        let payload = loadPayload()
        var didChange = false

        for widgetBook in payload.currentlyReading {
            if let matched = books.first(where: { $0.id == widgetBook.id }) {
                if widgetBook.currentPage > (matched.currentPage ?? 0) {
                    matched.setProgress(to: widgetBook.currentPage)
                    didChange = true
                }
            }
        }

        if didChange {
            performSync(books: books, goalsYear: Calendar.current.component(.year, from: Date()), goalTarget: 20)
        }
    }
    // MARK: - Private Helpers
    private func calculateReadingStreak(books: [Book]) -> Int {
        let readDates = books.compactMap { $0.finishedDate }
        guard !readDates.isEmpty else { return 0 }

        let sortedDates = Set(readDates.map { Calendar.current.startOfDay(for: $0) }).sorted(by: >)
        var streak = 0
        var checkDate = Calendar.current.startOfDay(for: Date())

        // Check if there was a finish today or yesterday
        if let first = sortedDates.first, Calendar.current.isDateInToday(first) || Calendar.current.isDateInYesterday(first) {
            checkDate = first
            streak = 1
            for date in sortedDates.dropFirst() {
                if let prevDay = Calendar.current.date(byAdding: .day, value: -1, to: checkDate),
                   Calendar.current.isDate(date, inSameDayAs: prevDay) {
                    streak += 1
                    checkDate = date
                } else {
                    break
                }
            }
        }

        return streak
    }
}
