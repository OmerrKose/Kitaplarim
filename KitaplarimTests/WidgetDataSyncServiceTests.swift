//
//  WidgetDataSyncServiceTests.swift
//  KitaplarimTests
//
//  Created by Ömer Köse on 14.09.2026.
//

import XCTest
import ActivityKit
import SwiftUI
@testable import Kitaplarim

final class WidgetDataSyncServiceTests: XCTestCase {

    @MainActor
    func test_widgetSync_latestReadBookBecomesFirst() {
        let bookA = Book(
            title: "Book A",
            authors: ["Author A"],
            pageCount: 300,
            status: .reading,
            addedDate: Date().addingTimeInterval(-10000)
        )
        let bookB = Book(
            title: "Book B",
            authors: ["Author B"],
            pageCount: 200,
            status: .reading,
            addedDate: Date().addingTimeInterval(-20000)
        )

        WidgetDataSyncService.shared.markBookAsActiveRead(bookId: bookA.id)
        WidgetDataSyncService.shared.syncImmediately(books: [bookA, bookB])

        var payload = WidgetDataSyncService.shared.loadPayload()
        XCTAssertEqual(payload.currentlyReading.first?.id, bookA.id)

        bookB.setProgress(to: 45)
        WidgetDataSyncService.shared.markBookAsActiveRead(bookId: bookB.id)
        WidgetDataSyncService.shared.syncImmediately(books: [bookA, bookB])

        payload = WidgetDataSyncService.shared.loadPayload()
        XCTAssertEqual(payload.currentlyReading.first?.id, bookB.id)
        XCTAssertEqual(payload.currentlyReading.first?.currentPage, 45)
    }

    @MainActor
    func test_widgetSync_sortsByLastReadDateWhenNoExplicitActiveId() {
        let now = Date()
        let olderBook = Book(
            title: "Older Read Book",
            authors: ["Author 1"],
            status: .reading,
            addedDate: now.addingTimeInterval(-5000),
            lastReadDate: now.addingTimeInterval(-2000)
        )
        let newerBook = Book(
            title: "Newer Read Book",
            authors: ["Author 2"],
            status: .reading,
            addedDate: now.addingTimeInterval(-10000),
            lastReadDate: now.addingTimeInterval(-100)
        )

        UserDefaults(suiteName: WidgetDataSyncService.appGroupIdentifier)?.removeObject(forKey: WidgetDataSyncService.lastReadBookIdKey)

        WidgetDataSyncService.shared.syncImmediately(books: [olderBook, newerBook])
        let payload = WidgetDataSyncService.shared.loadPayload()

        XCTAssertEqual(payload.currentlyReading.first?.id, newerBook.id)
    }

    @MainActor
    func test_widgetIncrementPage_isNotOverwrittenByAppSyncAndReconcilesIntoBook() {
        let book = Book(
            title: "Tutunamayanlar",
            authors: ["Oğuz Atay"],
            pageCount: 724,
            status: .reading,
            currentPage: 100
        )
        let initialUpdatedAt = book.updatedAt.addingTimeInterval(-60)
        book.updatedAt = initialUpdatedAt

        WidgetDataSyncService.shared.syncImmediately(books: [book])
        WidgetDataSyncService.shared.incrementPage(bookId: book.id, by: 10)

        // Even if the app triggers syncImmediately before explicit reconcileFromWidget,
        // pending widget pages must be applied to the book and preserved in the payload.
        WidgetDataSyncService.shared.syncImmediately(books: [book])

        XCTAssertEqual(book.currentPage, 110)
        XCTAssertGreaterThan(book.updatedAt, initialUpdatedAt)

        let payload = WidgetDataSyncService.shared.loadPayload()
        XCTAssertEqual(payload.currentlyReading.first(where: { $0.id == book.id })?.currentPage, 110)
    }

    @MainActor
    func test_attachCoverFilename_updatesOnlyThatBookAndIgnoresUnknownIds() {
        let book = Book(
            title: "İnce Memed",
            authors: ["Yaşar Kemal"],
            pageCount: 400,
            status: .reading,
            currentPage: 120
        )
        WidgetDataSyncService.shared.syncImmediately(books: [book])
        let before = WidgetDataSyncService.shared.loadPayload()

        WidgetDataSyncService.shared.attachCoverFilename("unknown.jpg", for: UUID())
        XCTAssertEqual(WidgetDataSyncService.shared.loadPayload().lastUpdated, before.lastUpdated)

        WidgetDataSyncService.shared.attachCoverFilename("cover.jpg", for: book.id)
        let item = WidgetDataSyncService.shared.loadPayload().currentlyReading.first(where: { $0.id == book.id })
        XCTAssertEqual(item?.coverFilename, "cover.jpg")
        XCTAssertEqual(item?.currentPage, 120)
        XCTAssertEqual(item?.title, "İnce Memed")
    }

    func test_clockString_padsHoursOnlyWhenRequested() {
        XCTAssertEqual(ReadingSessionActivityAttributes.clockString(65), "01:05")
        XCTAssertEqual(ReadingSessionActivityAttributes.clockString(3_903), "01:05:03")
        XCTAssertEqual(ReadingSessionActivityAttributes.clockString(3_903, padsHours: false), "1:05:03")
        XCTAssertEqual(ReadingSessionActivityAttributes.clockString(-5), "00:00")
    }

    func test_liveActivity_startsAndRemainsActive_overlay() async throws {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }

        await MainActor.run {
            ReadingLiveActivityService.shared.startActivity(
                bookTitle: "Test Live Book",
                bookAuthor: "Author",
                startPage: 12,
                totalPages: 240,
                sessionStartDate: Date()
            )
        }

        let activities = Activity<ReadingSessionActivityAttributes>.activities
        XCTAssertFalse(activities.isEmpty, "Live Activity should be started")

        try await Task.sleep(nanoseconds: 2_500_000_000)

        let activitiesAfterWait = Activity<ReadingSessionActivityAttributes>.activities
        XCTAssertFalse(activitiesAfterWait.isEmpty, "Live Activity should remain active after 2.5s")

        await MainActor.run {
            ReadingLiveActivityService.shared.endActivity()
        }
    }
}
