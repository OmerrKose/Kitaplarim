//
//  LibraryListTests.swift
//  KitaplarimTests
//
//  Created by Ömer Köse on 07.11.2026.
//

import XCTest
@testable import Kitaplarim

final class LibraryListTests: XCTestCase {

    func test_orderedBooks_whenOrderMatchesExactBooks_returnsExactOrder() {
        let b1 = makeBook(title: "Book 1", addedDate: Date().addingTimeInterval(10))
        let b2 = makeBook(title: "Book 2", addedDate: Date().addingTimeInterval(20))
        let b3 = makeBook(title: "Book 3", addedDate: Date().addingTimeInterval(30))

        let books = [b1, b2, b3]
        let customOrder = [b3.id, b1.id, b2.id]

        let result = LibraryList.orderedBooks(from: books, order: customOrder)
        XCTAssertEqual(result.map(\.id), [b3.id, b1.id, b2.id])
    }

    func test_orderedBooks_whenOrderHasMissingIDs_omitsMissingIDs() {
        let b1 = makeBook(title: "Book 1")
        let b2 = makeBook(title: "Book 2")
        let deletedID = UUID()

        let books = [b1, b2]
        let customOrder = [deletedID, b2.id, b1.id]

        let result = LibraryList.orderedBooks(from: books, order: customOrder)
        XCTAssertEqual(result.map(\.id), [b2.id, b1.id])
    }

    func test_orderedBooks_whenOrderHasDuplicates_doesNotDuplicateBooks() {
        let b1 = makeBook(title: "Book 1")
        let b2 = makeBook(title: "Book 2")

        let books = [b1, b2]
        let customOrder = [b1.id, b1.id, b2.id, b1.id]

        let result = LibraryList.orderedBooks(from: books, order: customOrder)
        XCTAssertEqual(result.map(\.id), [b1.id, b2.id])
    }

    func test_orderedBooks_withLeftovers_placesOrderFirstThenLeftoversByDateAdded() {
        let baseDate = Date(timeIntervalSince1970: 1_700_000_000)
        let b1 = makeBook(title: "Ordered 1", addedDate: baseDate.addingTimeInterval(100))
        let b2 = makeBook(title: "Ordered 2", addedDate: baseDate.addingTimeInterval(200))

        // Leftover books not in bookOrder:
        let leftoverOld = makeBook(title: "Leftover Old", addedDate: baseDate.addingTimeInterval(10))
        let leftoverNew = makeBook(title: "Leftover New", addedDate: baseDate.addingTimeInterval(300))
        let leftoverMid = makeBook(title: "Leftover Mid", addedDate: baseDate.addingTimeInterval(150))

        let allBooks = [leftoverNew, b1, leftoverOld, b2, leftoverMid]
        let customOrder = [b2.id, b1.id] // User explicitly reordered b2 before b1

        let result = LibraryList.orderedBooks(from: allBooks, order: customOrder)
        // b2 and b1 must come first, followed by leftovers sorted by addedDate ascending:
        // leftoverOld (10), leftoverMid (150), leftoverNew (300)
        XCTAssertEqual(result.map(\.id), [b2.id, b1.id, leftoverOld.id, leftoverMid.id, leftoverNew.id])
    }

    func test_orderedBooks_whenOrderEmpty_sortsAllByDateAddedAscending() {
        let baseDate = Date(timeIntervalSince1970: 1_700_000_000)
        let b1 = makeBook(title: "Book 1", addedDate: baseDate.addingTimeInterval(300))
        let b2 = makeBook(title: "Book 2", addedDate: baseDate.addingTimeInterval(100))
        let b3 = makeBook(title: "Book 3", addedDate: baseDate.addingTimeInterval(200))

        let books = [b1, b2, b3]
        let result = LibraryList.orderedBooks(from: books, order: [])

        XCTAssertEqual(result.map(\.id), [b2.id, b3.id, b1.id])
    }

    // MARK: - Helper

    private func makeBook(
        title: String,
        addedDate: Date = Date()
    ) -> Book {
        Book(
            id: UUID(),
            title: title,
            authors: ["Test Author"],
            status: .wantToRead,
            addedDate: addedDate
        )
    }
}
