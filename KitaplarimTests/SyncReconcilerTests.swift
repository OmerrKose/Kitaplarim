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
}
