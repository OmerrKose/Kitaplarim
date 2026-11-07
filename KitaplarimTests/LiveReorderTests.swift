//
//  LiveReorderTests.swift
//  KitaplarimTests
//
//  Created by Ömer Köse on 07.11.2026.
//

import XCTest
@testable import Kitaplarim

final class LiveReorderTests: XCTestCase {

    // MARK: - 1. Live Move Index Computation Tests

    func test_destinationOffset_whenMovingForward_incrementsTargetIndex() {
        // When moving element at index 0 to occupy index 2,
        // SwiftUI Array.move requires toOffset: 3
        XCTAssertEqual(LiveReorderMath.destinationOffset(from: 0, to: 2), 3)
        XCTAssertEqual(LiveReorderMath.destinationOffset(from: 1, to: 4), 5)
    }

    func test_destinationOffset_whenMovingBackward_usesTargetIndex() {
        // When moving element at index 3 to occupy index 1,
        // SwiftUI Array.move requires toOffset: 1
        XCTAssertEqual(LiveReorderMath.destinationOffset(from: 3, to: 1), 1)
        XCTAssertEqual(LiveReorderMath.destinationOffset(from: 2, to: 0), 0)
    }

    func test_destinationOffset_whenIndicesEqual_returnsTargetIndex() {
        XCTAssertEqual(LiveReorderMath.destinationOffset(from: 2, to: 2), 2)
    }

    func test_moveItem_forward() {
        var items = ["A", "B", "C", "D"]
        LiveReorderMath.moveItem(in: &items, from: 0, to: 2)
        XCTAssertEqual(items, ["B", "C", "A", "D"])
    }

    func test_moveItem_backward() {
        var items = ["A", "B", "C", "D"]
        LiveReorderMath.moveItem(in: &items, from: 2, to: 0)
        XCTAssertEqual(items, ["C", "A", "B", "D"])
    }

    func test_moveItem_toLastIndex() {
        var items = ["A", "B", "C", "D"]
        LiveReorderMath.moveItem(in: &items, from: 1, to: 3)
        XCTAssertEqual(items, ["A", "C", "D", "B"])
    }

    func test_moveItem_fromLastIndex() {
        var items = ["A", "B", "C", "D"]
        LiveReorderMath.moveItem(in: &items, from: 3, to: 1)
        XCTAssertEqual(items, ["A", "D", "B", "C"])
    }

    func test_moveItem_sameIndex_isNoOp() {
        var items = ["A", "B", "C", "D"]
        LiveReorderMath.moveItem(in: &items, from: 1, to: 1)
        XCTAssertEqual(items, ["A", "B", "C", "D"])
    }

    func test_moveItem_outOfBounds_isNoOp() {
        var items = ["A", "B", "C", "D"]
        LiveReorderMath.moveItem(in: &items, from: -1, to: 2)
        XCTAssertEqual(items, ["A", "B", "C", "D"])

        LiveReorderMath.moveItem(in: &items, from: 1, to: 10)
        XCTAssertEqual(items, ["A", "B", "C", "D"])
    }

    func test_movingItem_byIdentifiableID() {
        struct MockItem: Identifiable, Equatable {
            let id: String
            let name: String
        }

        let a = MockItem(id: "1", name: "One")
        let b = MockItem(id: "2", name: "Two")
        let c = MockItem(id: "3", name: "Three")
        let d = MockItem(id: "4", name: "Four")

        var items = [a, b, c, d]
        let moved = LiveReorderMath.moveItem(in: &items, draggingID: "1", targetID: "3")
        XCTAssertTrue(moved)
        XCTAssertEqual(items.map(\.id), ["2", "3", "1", "4"])

        // Non-existent ID returns false
        let invalidMove = LiveReorderMath.moveItem(in: &items, draggingID: "99", targetID: "2")
        XCTAssertFalse(invalidMove)
        XCTAssertEqual(items.map(\.id), ["2", "3", "1", "4"])
    }

    // MARK: - 2. LibraryList Pure Book Ordering Function Tests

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

    // MARK: - 3. ItemProvider Cleanup Token Deinit Tests

    func test_itemProvider_cleanupToken_firesDeinitOnRelease() {
        let exp = expectation(description: "Token deinit executed on MainActor")
        var provider: NSItemProvider? = NSItemProvider(object: "test" as NSString)
        provider?.attachCleanupToken {
            exp.fulfill()
        }
        provider = nil
        wait(for: [exp], timeout: 2.0)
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
