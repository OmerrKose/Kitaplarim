//
//  StatisticsViewModelTests.swift
//  KitaplarimTests
//
//  Created by Ömer Köse on 25.02.2026.
//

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
}
