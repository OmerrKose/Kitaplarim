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

    func test_update_calculatesBasicCountsCorrectly() {
        // Given
        let book1 = Book(title: "Book 1", authors: ["Author A"], status: .read)
        let book2 = Book(title: "Book 2", authors: ["Author B"], status: .reading)
        let book3 = Book(title: "Book 3", authors: ["Author C"], status: .wantToRead)
        let books = [book1, book2, book3]

        // When
        sut.update(from: books)

        // Then
        XCTAssertEqual(sut.totalBooks, 3)
        XCTAssertEqual(sut.readBooks, 1)
        XCTAssertEqual(sut.readingBooks, 1)
        XCTAssertEqual(sut.wantToReadBooks, 1)
    }

    func test_update_calculatesTotalPagesReadCorrectly() {
        // Given
        let finishedBook = Book(title: "Finished", authors: ["A"], pageCount: 300, status: .read)
        let readingBook = Book(title: "Reading", authors: ["B"], pageCount: 400, status: .reading, currentPage: 150)
        let unreadBook = Book(title: "Unread", authors: ["C"], pageCount: 200, status: .wantToRead)

        // When
        sut.update(from: [finishedBook, readingBook, unreadBook])

        // Then
        // 300 (finished) + 150 (current page of reading) = 450
        XCTAssertEqual(sut.totalPagesRead, 450)
    }

    func test_update_evaluatesBadgesUnlocking() {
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
        sut.update(from: readBooks)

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
        XCTAssertTrue(textComplete.contains("Tamamlandı"))

        let textNoGoal = sut.goalStatusText(current: 0, target: 0)
        XCTAssertEqual(textNoGoal, "Hedef Belirlenmedi")
    }
}
