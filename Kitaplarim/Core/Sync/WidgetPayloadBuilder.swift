//
//  WidgetPayloadBuilder.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.10.2026.
//

import Foundation

public struct WidgetPayloadBuilder: Sendable {

    /// Builds the complete WidgetSharedPayload from a list of SwiftData Book models.
    @MainActor
    static func buildPayload(
        books: [Book],
        goalsYear: Int,
        goalTarget: Int,
        activeBookId: String?,
        coverCache: WidgetCoverCacheService? = nil,
        onAsyncCoverCached: (@Sendable @MainActor (UUID, String) -> Void)? = nil
    ) -> WidgetSharedPayload {
        let cache = coverCache ?? .shared
        let currentYear = goalsYear
        let targetGoal = goalTarget > 0 ? goalTarget : 20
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

        let readingDataList: [CurrentlyReadingWidgetData] = readingBooks.map { book in
            let bookId = book.id
            let filename = cache.cacheCover(
                bookId: bookId,
                coverImageData: book.coverImageData,
                thumbnailURL: book.thumbnailURL,
                onAsyncCached: { cachedFilename in
                    if let onAsyncCoverCached {
                        onAsyncCoverCached(bookId, cachedFilename)
                    }
                }
            )

            return CurrentlyReadingWidgetData(
                id: book.id,
                title: book.title,
                author: book.authors.first ?? "Bilinmeyen Yazar",
                currentPage: book.currentPage ?? 0,
                totalPages: book.pageCount ?? 0,
                coverImageData: nil,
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

        return WidgetSharedPayload(
            currentlyReading: readingDataList,
            goal: goalData,
            quotes: allQuotes,
            lastUpdated: Date()
        )
    }

    /// Calculates continuous reading streak across all books using StreakCalculator
    static func calculateReadingStreak(books: [Book]) -> Int {
        StreakCalculator.calculateCurrentStreak(activeDates: StreakCalculator.activeDates(books: books))
    }
}
