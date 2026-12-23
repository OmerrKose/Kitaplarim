//
//  StatisticsViewModelTests.swift
//  KitaplarimTests
//
//  Created by Ömer Köse on 25.02.2026.
//

import SwiftData
import XCTest
@testable import Kitaplarim

final class StatisticsViewModelTests: XCTestCase {
    var sut: StatisticsViewModel!

    override func setUp() {
        super.setUp()
        sut = StatisticsViewModel()
    }

    override func tearDown() {
        sut = nil
        super.tearDown()
    }

    func test_updateYearSummary_countsSelectedYearFinishedBooksAndPages() {
        // Given
        let lastYear = Calendar.current.date(byAdding: .year, value: -1, to: Date())!
        let finishedThisYear = Book(title: "Finished", authors: ["A"], pageCount: 300, status: .read, finishedDate: Date())
        let finishedLastYear = Book(title: "Old", authors: ["B"], pageCount: 500, status: .read, finishedDate: lastYear)
        let readingBook = Book(title: "Reading", authors: ["C"], pageCount: 400, status: .reading, currentPage: 150)
        let unreadBook = Book(title: "Unread", authors: ["D"], pageCount: 200, status: .wantToRead)
        let books = [finishedThisYear, finishedLastYear, readingBook, unreadBook]

        // When
        sut.updateYearSummary(from: books)

        // Then: 300 (finished this year) + 150 (current page of the book in progress)
        XCTAssertEqual(sut.currentYearFinishedBooks, 1)
        XCTAssertEqual(sut.currentYearPagesRead, 450)

        // When: a past year is selected, books in progress no longer count
        sut.selectedYear = Calendar.current.component(.year, from: lastYear)
        sut.updateYearSummary(from: books)

        // Then
        XCTAssertEqual(sut.currentYearFinishedBooks, 1)
        XCTAssertEqual(sut.currentYearPagesRead, 500)
    }

    func test_updateAnalytics_countsEachBookOncePerGenre() {
        // Given: " Roman " trims to a category the book already has
        let book1 = Book(title: "Book 1", authors: ["A"], categories: ["Roman", " Roman ", "Tarih"], status: .read, finishedDate: Date())
        let book2 = Book(title: "Book 2", authors: ["B"], categories: ["Roman"], status: .read, finishedDate: Date())

        // When
        sut.updateAnalytics(from: [book1, book2])

        // Then
        XCTAssertEqual(sut.topGenres.map(\.name), ["Roman", "Tarih"])
        XCTAssertEqual(sut.topGenres.map(\.count), [2, 1])
        XCTAssertEqual(sut.topGenres.map(\.paletteIndex), [0, 1])
    }

    func test_updateAnalytics_evaluatesBadgesUnlocking() {
        // Given
        var readBooks: [Book] = []
        for i in 1...6 {
            let book = Book(
                title: "Book \(i)",
                authors: ["Author"],
                pageCount: 200,
                categories: i % 2 == 0 ? ["Fiction"] : ["History"],
                status: .read,
                finishedDate: Date()
            )
            readBooks.append(book)
        }

        // When
        sut.updateAnalytics(from: readBooks)

        // Then
        let firstStepBadge = sut.badges.first(where: { $0.id == "first_step" })
        XCTAssertNotNil(firstStepBadge)
        XCTAssertTrue(firstStepBadge?.isUnlocked ?? false)

        let bookworm5Badge = sut.badges.first(where: { $0.id == "bookworm_5" })
        XCTAssertNotNil(bookworm5Badge)
        XCTAssertTrue(bookworm5Badge?.isUnlocked ?? false)

        let bibliophile10Badge = sut.badges.first(where: { $0.id == "bibliophile_10" })
        XCTAssertNotNil(bibliophile10Badge)
        XCTAssertFalse(bibliophile10Badge?.isUnlocked ?? true)
    }

    func test_goalStatusText_returnsCorrectStatus() {
        let textComplete = sut.goalStatusText(current: 12, target: 12)
        XCTAssertEqual(textComplete, "Hedef Tamamlandı")

        let textNoGoal = sut.goalStatusText(current: 0, target: 0)
        XCTAssertEqual(textNoGoal, "Hedef Belirlenmedi")

        // June: pace for a 12-book goal is 6 books (7 months left including June -> 10 / 7 = 2/mo).
        let june = DateComponents(calendar: .current, year: 2026, month: 6, day: 15).date!
        XCTAssertEqual(sut.goalStatusText(current: 2, target: 12, now: june), "Hedefe 10 kitap kaldı · ayda ~2 kitap")
        XCTAssertEqual(sut.goalStatusText(current: 6, target: 12, now: june), "Plana göre tam yerindesin")
        XCTAssertEqual(sut.goalStatusText(current: 9, target: 12, now: june), "Planın 3 kitap önündesin")
        // Zero books read: neutral remaining message instead of blaming pace.
        let january = DateComponents(calendar: .current, year: 2026, month: 1, day: 10).date!
        XCTAssertEqual(sut.goalStatusText(current: 0, target: 5, now: january), "Hedefe 5 kitap kaldı")
        // December (monthsLeft == 1): avoid redundant "ayda ~N kitap" wording.
        let december = DateComponents(calendar: .current, year: 2026, month: 12, day: 15).date!
        XCTAssertEqual(sut.goalStatusText(current: 2, target: 12, now: december), "Yıl sonuna 10 kitap kaldı")
    }

    func test_pagesBreakdownTotal_matchesCurrentYearPagesRead() {
        let now = Date()
        let currentYear = Calendar.current.component(.year, from: now)
        let lastYear = Calendar.current.date(byAdding: .year, value: -1, to: now)!

        let finishedA = Book(title: "Alpha", authors: ["A"], pageCount: 320, status: .read, finishedDate: now)
        let finishedB = Book(title: "Beta", authors: ["B"], pageCount: 180, status: .read, finishedDate: now)
        let finishedNoPages = Book(title: "NoPages", authors: ["C"], pageCount: nil, status: .read, finishedDate: now)
        let readingBook = Book(title: "Reading", authors: ["D"], pageCount: 400, status: .reading, currentPage: 125)
        let lastYearBook = Book(title: "LastYear", authors: ["E"], pageCount: 500, status: .read, finishedDate: lastYear)
        let books = [finishedA, finishedB, finishedNoPages, readingBook, lastYearBook]

        sut.selectedYear = currentYear
        sut.updateYearSummary(from: books)
        let groups = sut.breakdown(.pages, books: books, now: now)

        let breakdownTotal = groups
            .flatMap(\.books)
            .compactMap(\.value)
            .reduce(0, +)

        XCTAssertEqual(breakdownTotal, sut.currentYearPagesRead)
        XCTAssertEqual(breakdownTotal, 625)
        XCTAssertEqual(groups.count, 2)
        XCTAssertEqual(groups[0].id, "pages")
        XCTAssertEqual(groups[0].books.count, 3)
        XCTAssertEqual(groups[1].id, "missing_pages")
        XCTAssertEqual(groups[1].books.map(\.book.title), ["NoPages"])
    }

    func test_authorsScope_includesOnlySelectedYearFinishedBooks() {
        let now = Date()
        let currentYear = Calendar.current.component(.year, from: now)
        let lastYear = Calendar.current.date(byAdding: .year, value: -1, to: now)!

        let finishedThisYear = Book(title: "Now", authors: ["Yazar A"], pageCount: 200, status: .read, finishedDate: now)
        let finishedLastYear = Book(title: "Old", authors: ["Yazar B"], pageCount: 300, status: .read, finishedDate: lastYear)
        let readingBook = Book(title: "Reading", authors: ["Yazar C"], pageCount: 250, status: .reading, currentPage: 50)
        let wantToReadBook = Book(title: "Planned", authors: ["Yazar D"], pageCount: 180, status: .wantToRead)
        let books = [finishedThisYear, finishedLastYear, readingBook, wantToReadBook]

        sut.selectedYear = currentYear
        sut.updateAnalytics(from: books)
        let groups = sut.breakdown(.authors(), books: books, now: now)

        XCTAssertEqual(sut.topAuthors.map(\.name), ["Yazar A"])
        XCTAssertEqual(sut.topAuthors.map(\.count), [1])
        XCTAssertEqual(groups.map(\.id), ["Yazar A"])
        XCTAssertEqual(groups.first?.books.map(\.book.title), ["Now"])
    }

    func test_cumulativeSeries_isMonotonicAndTracksPreviousYearSeparately() {
        let cal = Calendar.current
        let d2025Jan = DateComponents(calendar: cal, year: 2025, month: 1, day: 10).date!
        let d2025Jun = DateComponents(calendar: cal, year: 2025, month: 6, day: 20).date!
        let d2026Feb = DateComponents(calendar: cal, year: 2026, month: 2, day: 5).date!
        let d2026Apr = DateComponents(calendar: cal, year: 2026, month: 4, day: 18).date!
        let now = DateComponents(calendar: cal, year: 2026, month: 5, day: 10).date!

        let books = [
            Book(title: "25-1", authors: ["A"], pageCount: 200, status: .read, finishedDate: d2025Jan),
            Book(title: "25-2", authors: ["A"], pageCount: 300, status: .read, finishedDate: d2025Jun),
            Book(title: "26-1", authors: ["A"], pageCount: 150, status: .read, finishedDate: d2026Feb),
            Book(title: "26-2", authors: ["A"], pageCount: 250, status: .read, finishedDate: d2026Apr)
        ]

        let comparison = sut.cumulativeSeries(for: 2026, books: books, now: now)
        XCTAssertEqual(comparison.currentSeries.count, 5)
        XCTAssertEqual(comparison.previousSeries.count, 12)
        XCTAssertTrue(comparison.hasPreviousYearData)

        // Monotonic non-decreasing for both books and pages
        for i in 1..<comparison.currentSeries.count {
            XCTAssertGreaterThanOrEqual(comparison.currentSeries[i].cumulativeBooks, comparison.currentSeries[i - 1].cumulativeBooks)
            XCTAssertGreaterThanOrEqual(comparison.currentSeries[i].cumulativePages, comparison.currentSeries[i - 1].cumulativePages)
        }
        XCTAssertEqual(comparison.currentSeries.last?.cumulativeBooks, 2)
        XCTAssertEqual(comparison.currentSeries.last?.cumulativePages, 400)
        XCTAssertEqual(comparison.previousSeries.last?.cumulativeBooks, 2)
        XCTAssertEqual(comparison.previousSeries.last?.cumulativePages, 500)

        // When no prior-year books exist, previousSeries is empty
        let noPrev = sut.cumulativeSeries(for: 2025, books: books, now: now)
        XCTAssertFalse(noPrev.hasPreviousYearData)
        XCTAssertTrue(noPrev.previousSeries.isEmpty)
        XCTAssertEqual(noPrev.currentSeries.count, 12)
    }

    @MainActor
    func test_badgeDeriveUnlockDate_andSyncUnlocksPersistence() throws {
        let cal = Calendar.current
        let baseDate = DateComponents(calendar: cal, year: 2025, month: 1, day: 1).date!
        let day: (Int) -> Date = { offset in cal.date(byAdding: .day, value: offset, to: baseDate)! }

        // Build 25 finished books with increasing finishedDate and addedDate
        var books: [Book] = []
        for i in 1...25 {
            let pages = (i == 3) ? 550 : 250
            let category: String
            switch i {
            case 1: category = "Roman"
            case 2: category = "Tarih"
            case 3: category = "Bilim"
            default: category = "Roman"
            }
            let book = Book(
                title: "Book \(i)",
                authors: ["Author"],
                pageCount: pages,
                categories: [category],
                status: .read,
                addedDate: day(i),
                finishedDate: day(i * 2),
                rating: i <= 5 ? 5 : nil
            )
            books.append(book)
        }

        XCTAssertEqual(Badge.deriveUnlockDate(for: "first_step", books: books), day(2))
        XCTAssertEqual(Badge.deriveUnlockDate(for: "bookworm_5", books: books), day(10))
        XCTAssertEqual(Badge.deriveUnlockDate(for: "bibliophile_10", books: books), day(20))
        XCTAssertEqual(Badge.deriveUnlockDate(for: "master_reader_25", books: books), day(50))
        XCTAssertEqual(Badge.deriveUnlockDate(for: "marathoner", books: books), day(6))
        // 250 + 250 + 550 = 1050 reached on book 3 (day 6)
        XCTAssertEqual(Badge.deriveUnlockDate(for: "page_turner_1000", books: books), day(6))
        XCTAssertEqual(Badge.deriveUnlockDate(for: "collector_10", books: books), day(10))
        XCTAssertEqual(Badge.deriveUnlockDate(for: "genre_explorer", books: books), day(6))
        XCTAssertNil(Badge.deriveUnlockDate(for: "critic", books: books))

        // Verify SwiftData persistence & relock cleanup
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: BadgeUnlock.self, configurations: config)
        let context = container.mainContext
        let now = day(100)

        let initialBadges = Badge.allBadges(for: books)
        let synced = Badge.syncUnlocks(badges: initialBadges, books: books, context: context, now: now)
        XCTAssertEqual(synced.first(where: { $0.id == "first_step" })?.unlockedAt, day(2))
        XCTAssertEqual(synced.first(where: { $0.id == "critic" })?.unlockedAt, now)

        // Relock: when books become empty, BadgeUnlock records are deleted
        let relocked = Badge.syncUnlocks(badges: Badge.allBadges(for: []), books: [], context: context, now: day(101))
        XCTAssertTrue(relocked.allSatisfy { $0.unlockedAt == nil })
        let remaining = try context.fetch(FetchDescriptor<BadgeUnlock>())
        XCTAssertTrue(remaining.isEmpty)
    }

    func test_topGenres_isEmptyWhenSelectedYearHasNoFinishedBooks() {
        let now = Date()
        let currentYear = Calendar.current.component(.year, from: now)
        let lastYear = Calendar.current.date(byAdding: .year, value: -1, to: now)!
        let oldBook = Book(title: "Old", authors: ["A"], categories: ["Roman"], status: .read, finishedDate: lastYear)

        sut.selectedYear = currentYear
        sut.updateAnalytics(from: [oldBook])

        XCTAssertTrue(sut.topGenres.isEmpty)
        XCTAssertTrue(sut.topAuthors.isEmpty)
        XCTAssertEqual(sut.totalRatedBooksCount, 0)
        XCTAssertTrue(sut.ratingDistribution.allSatisfy { $0.count == 0 })
    }

    func test_cumulativeSeries_distributesPagesAcrossReadingLogMonths() {
        let cal = Calendar.current
        let mar = DateComponents(calendar: cal, year: 2026, month: 3, day: 10).date!
        let jun = DateComponents(calendar: cal, year: 2026, month: 6, day: 15).date!
        let dec = DateComponents(calendar: cal, year: 2026, month: 12, day: 20).date!
        let now = DateComponents(calendar: cal, year: 2026, month: 12, day: 23).date!

        // Finished in December (724 pages), but read across March, June, December.
        let book = Book(title: "Uzun Roman", authors: ["A"], pageCount: 724, status: .read, finishedDate: dec)
        let activeBook = Book(title: "Devam", authors: ["B"], pageCount: 400, status: .reading, currentPage: 200)
        let logs = [
            DailyReadingLog(day: mar, pagesRead: 250, minutesRead: 60),
            DailyReadingLog(day: jun, pagesRead: 300, minutesRead: 80),
            DailyReadingLog(day: dec, pagesRead: 174, minutesRead: 45)
        ]

        let comparison = sut.cumulativeSeries(for: 2026, books: [book, activeBook], dailyLogs: logs, now: now)

        XCTAssertEqual(comparison.pageSource, .readingLogs)
        XCTAssertEqual(comparison.currentSeries[2].monthlyPages, 250)
        XCTAssertEqual(comparison.currentSeries[5].monthlyPages, 300)
        XCTAssertEqual(comparison.currentSeries[11].monthlyPages, 174)
        // Monthly sum equals final cumulative value; activeBook.currentPage is not dumped into December.
        let sumMonthlyPages = comparison.currentSeries.reduce(0) { $0 + $1.monthlyPages }
        XCTAssertEqual(sumMonthlyPages, comparison.currentSeries.last?.cumulativePages)
        XCTAssertEqual(sumMonthlyPages, 724)
        let sumMonthlyBooks = comparison.currentSeries.reduce(0) { $0 + $1.monthlyBooks }
        XCTAssertEqual(sumMonthlyBooks, comparison.currentSeries.last?.cumulativeBooks)
        XCTAssertEqual(sumMonthlyBooks, 1)
    }

    func test_cumulativeSeries_fallsBackToFinishMonthWhenYearHasNoLogs() {
        let cal = Calendar.current
        let d2025May = DateComponents(calendar: cal, year: 2025, month: 5, day: 10).date!
        let d2026Feb = DateComponents(calendar: cal, year: 2026, month: 2, day: 10).date!
        let now = DateComponents(calendar: cal, year: 2026, month: 6, day: 1).date!

        let oldBook = Book(title: "2025", authors: ["A"], pageCount: 320, status: .read, finishedDate: d2025May)
        let newBook = Book(title: "2026", authors: ["A"], pageCount: 200, status: .read, finishedDate: d2026Feb)
        let logs2026 = [DailyReadingLog(day: d2026Feb, pagesRead: 200, minutesRead: 40)]

        // 2025 has no logs -> finishMonth fallback
        let series2025 = sut.cumulativeSeries(for: 2025, books: [oldBook], dailyLogs: [], now: now)
        XCTAssertEqual(series2025.pageSource, .finishMonth)
        XCTAssertEqual(series2025.currentSeries[4].monthlyPages, 320)

        // 2026 has logs while 2025 has finishMonth -> page comparison disabled, book comparison enabled
        let series2026 = sut.cumulativeSeries(for: 2026, books: [oldBook, newBook], dailyLogs: logs2026, now: now)
        XCTAssertEqual(series2026.pageSource, .readingLogs)
        XCTAssertEqual(series2026.previousPageSource, .finishMonth)
        XCTAssertTrue(series2026.canComparePreviousYear(for: .books))
        XCTAssertFalse(series2026.canComparePreviousYear(for: .pages))
    }

    func test_dailyGoalCalculator_pagesByDayUsesMaxOfLogAndSession() {
        let cal = Calendar.current
        let day1Morning = DateComponents(calendar: cal, year: 2026, month: 4, day: 5, hour: 9).date!
        let day1Evening = DateComponents(calendar: cal, year: 2026, month: 4, day: 5, hour: 21).date!
        let day2 = DateComponents(calendar: cal, year: 2026, month: 4, day: 6, hour: 12).date!

        let logs = [
            DailyReadingLog(day: day1Morning, pagesRead: 30, minutesRead: 20),
            DailyReadingLog(day: day2, pagesRead: 50, minutesRead: 30)
        ]
        let sessions = [
            ReadingSession(date: day1Evening, durationSeconds: 1800, startPage: 10, endPage: 55),
            ReadingSession(date: day2, durationSeconds: 600, startPage: 55, endPage: 75)
        ]

        let map = DailyGoalCalculator.pagesByDay(dailyLogs: logs, sessions: sessions, calendar: cal)
        XCTAssertEqual(map[cal.startOfDay(for: day1Morning)], 45)
        XCTAssertEqual(map[cal.startOfDay(for: day2)], 50)
    }
}
