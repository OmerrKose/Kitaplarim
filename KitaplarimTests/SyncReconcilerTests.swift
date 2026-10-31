//
//  SyncReconcilerTests.swift
//  KitaplarimTests
//
//  Created by Ömer Köse on 31.10.2026.
//

import XCTest
@testable import Kitaplarim

final class SyncReconcilerTests: XCTestCase {

    func test_reconcile_handlesDuplicateIdsWithoutCrashing_andKeepsNewestUpdatedAt() {
        let id = UUID().uuidString
        let date1 = Date(timeIntervalSince1970: 1000)
        let date2 = Date(timeIntervalSince1970: 2000)

        let localDuplicate1 = UserBookSyncDto(id: id, title: "Older Title", authors: ["Author A"], updatedAt: date1)
        let localDuplicate2 = UserBookSyncDto(id: id, title: "Newer Title", authors: ["Author A"], updatedAt: date2)

        // Incoming server change is older than localDuplicate2, but newer than localDuplicate1
        let serverDate = Date(timeIntervalSince1970: 1500)
        let serverChange = UserBookSyncDto(id: id, title: "Server Title", authors: ["Author A"], updatedAt: serverDate)

        let actions = SyncReconciler.reconcile(
            serverChanges: [serverChange],
            against: [localDuplicate1, localDuplicate2]
        )

        // Because localDuplicate2 is newer than serverChange, action must be .noOp
        XCTAssertEqual(actions.count, 1)
        XCTAssertEqual(actions.first, .noOp)
    }

    func test_reconcile_updatesWhenServerIsNewer() {
        let id = UUID().uuidString
        let local = UserBookSyncDto(id: id, title: "Local Title", authors: ["Author A"], updatedAt: Date(timeIntervalSince1970: 1000))
        let server = UserBookSyncDto(id: id, title: "New Server Title", authors: ["Author A"], updatedAt: Date(timeIntervalSince1970: 2000))

        let actions = SyncReconciler.reconcile(
            serverChanges: [server],
            against: [local]
        )

        XCTAssertEqual(actions.count, 1)
        if case .update(let updated) = actions.first {
            XCTAssertEqual(updated.title, "New Server Title")
        } else {
            XCTFail("Expected .update but got \(String(describing: actions.first))")
        }
    }

    func test_reconcile_deletesWhenServerIsDeleted() {
        let id = UUID().uuidString
        let local = UserBookSyncDto(id: id, title: "To Be Deleted", authors: ["Author A"], updatedAt: Date(timeIntervalSince1970: 1000))
        let serverTombstone = UserBookSyncDto.tombstone(id: UUID(uuidString: id)!)

        let actions = SyncReconciler.reconcile(
            serverChanges: [serverTombstone],
            against: [local]
        )

        XCTAssertEqual(actions.count, 1)
        XCTAssertEqual(actions.first, .delete(id: id))
    }

    func test_reconcile_insertsNewBookWhenServerHasNew() {
        let id = UUID().uuidString
        let server = UserBookSyncDto(id: id, title: "Brand New Book", authors: ["Author B"], updatedAt: Date())

        let actions = SyncReconciler.reconcile(
            serverChanges: [server],
            against: []
        )

        XCTAssertEqual(actions.count, 1)
        if case .insert(let inserted) = actions.first {
            XCTAssertEqual(inserted.id, id)
            XCTAssertEqual(inserted.title, "Brand New Book")
        } else {
            XCTFail("Expected .insert but got \(String(describing: actions.first))")
        }
    }

    func test_diffForUpload_filtersBySinceAndDeduplicates() {
        let id1 = UUID().uuidString
        let date1 = Date(timeIntervalSince1970: 1000)
        let date2 = Date(timeIntervalSince1970: 3000)

        let bookOld = UserBookSyncDto(id: id1, title: "Old", authors: [], updatedAt: date1)
        let bookNew = UserBookSyncDto(id: UUID().uuidString, title: "New", authors: [], updatedAt: date2)

        let uploadChanges = SyncReconciler.diffForUpload(
            localBooks: [bookOld, bookNew],
            since: Date(timeIntervalSince1970: 2000),
            tombstoneIds: []
        )

        XCTAssertEqual(uploadChanges.count, 1)
        XCTAssertEqual(uploadChanges.first?.title, "New")
    }

    func test_loanFields_roundTripInUserBookSyncDto() throws {
        let bookId = UUID()
        let loanedAt = Date(timeIntervalSince1970: 1700000000)
        let dueDate = Date(timeIntervalSince1970: 1701209600)

        let book = Book(
            id: bookId,
            title: "Kuyucaklı Yusuf",
            authors: ["Sabahattin Ali"],
            loanedTo: "Ali",
            loanedAt: loanedAt,
            loanDueDate: dueDate
        )

        let dto = UserBookSyncDto(from: book)
        XCTAssertEqual(dto.id, bookId.uuidString)
        XCTAssertEqual(dto.loanedTo, "Ali")
        XCTAssertEqual(dto.loanedAt, loanedAt)
        XCTAssertEqual(dto.loanDueDate, dueDate)

        let encoded = try JSONEncoder().encode(dto)
        let decoded = try JSONDecoder().decode(UserBookSyncDto.self, from: encoded)

        XCTAssertEqual(decoded.id, bookId.uuidString)
        XCTAssertEqual(decoded.loanedTo, "Ali")
        XCTAssertEqual(decoded.loanedAt, loanedAt)
        XCTAssertEqual(decoded.loanDueDate, dueDate)
    }

    func test_reconcile_updatesLoanFieldsWhenServerIsNewer() {
        let id = UUID().uuidString
        let localDate = Date(timeIntervalSince1970: 1000)
        let serverDate = Date(timeIntervalSince1970: 2000)
        let loanedAt = Date(timeIntervalSince1970: 1500)
        let dueDate = Date(timeIntervalSince1970: 3000)

        let local = UserBookSyncDto(
            id: id,
            title: "Local Title",
            authors: ["Author A"],
            updatedAt: localDate,
            loanedTo: nil,
            loanedAt: nil,
            loanDueDate: nil
        )

        let server = UserBookSyncDto(
            id: id,
            title: "Local Title",
            authors: ["Author A"],
            updatedAt: serverDate,
            loanedTo: "Mehmet",
            loanedAt: loanedAt,
            loanDueDate: dueDate
        )

        let actions = SyncReconciler.reconcile(
            serverChanges: [server],
            against: [local]
        )

        XCTAssertEqual(actions.count, 1)
        if case .update(let updated) = actions.first {
            XCTAssertEqual(updated.loanedTo, "Mehmet")
            XCTAssertEqual(updated.loanedAt, loanedAt)
            XCTAssertEqual(updated.loanDueDate, dueDate)
        } else {
            XCTFail("Expected .update but got \(String(describing: actions.first))")
        }
    }

    func test_loanFields_backwardCompatibilityMissingFieldsDecodeAsNil() throws {
        let legacyJSON = """
        {
            "id": "\(UUID().uuidString)",
            "title": "Legacy Book",
            "authors": ["Author"],
            "currentPage": 0,
            "status": "wantToRead",
            "updatedAt": 1000.0,
            "isDeleted": false
        }
        """.data(using: .utf8)!

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        let decoded = try decoder.decode(UserBookSyncDto.self, from: legacyJSON)

        XCTAssertNil(decoded.loanedTo)
        XCTAssertNil(decoded.loanedAt)
        XCTAssertNil(decoded.loanDueDate)
    }
}
