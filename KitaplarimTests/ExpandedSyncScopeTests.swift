//
//  ExpandedSyncScopeTests.swift
//  KitaplarimTests
//
//  Created by Ömer Köse on 23.12.2026.
//

import SwiftData
import XCTest
@testable import Kitaplarim

final class ExpandedSyncScopeTests: XCTestCase {

    func test_allSyncDtos_roundTripAllFields() throws {
        let now = Date(timeIntervalSince1970: 1_766_500_000)
        let bookId = UUID()
        let listId = UUID()
        let sessionId = UUID()
        let quoteId = UUID()

        let book = Book(
            id: bookId,
            title: "Kürk Mantolu Madonna",
            authors: ["Sabahattin Ali"],
            isbn: "9789750842740",
            pageCount: 160,
            publisher: "Yapı Kredi Yayınları",
            publishedDate: "2020",
            descriptionText: "Klasik roman.",
            thumbnailURL: URL(string: "https://example.com/kmm.jpg"),
            genre: "Roman",
            categories: ["Roman", "Klasik"],
            tags: ["favori"],
            translators: ["Çevirmen"],
            series: "Modern Klasikler",
            seriesNumber: "1.5",
            languages: ["tr"],
            publicationPlace: "İstanbul",
            originalPublishedDate: "1943",
            purchaseDate: now,
            purchasePrice: 149.90,
            purchaseCurrency: "TRY",
            status: .read,
            addedDate: now,
            startedDate: now,
            finishedDate: now,
            rating: 5,
            personalNotes: "Çok etkileyici",
            quotes: [BookQuote(id: quoteId, text: "İnsanın içinde...", pageNumber: 42, dateAdded: now, note: "Not")],
            currentPage: 160,
            manualSortOrder: 3,
            lastReadDate: now,
            updatedAt: now
        )
        book.coverUpdatedAt = now

        let bookDto = UserBookSyncDto(from: book)
        XCTAssertTrue(bookDto.hasExtendedFields)
        XCTAssertEqual(bookDto.seriesNumber, "1.5")

        let listDto = ListSyncDto(
            id: listId.uuidString,
            name: "Favoriler",
            createdDate: now,
            sortOrder: 2,
            symbolName: "star.fill",
            hexColor: "#2E6F40",
            bookIds: [bookId.uuidString],
            coverUpdatedAt: now,
            updatedAt: now
        )
        let sessionDto = SessionSyncDto(
            id: sessionId.uuidString,
            bookId: bookId.uuidString,
            date: now,
            durationSeconds: 1800,
            startPage: 10,
            endPage: 45,
            notes: "Akşam okuması",
            updatedAt: now
        )
        let dailyDto = DailyLogSyncDto(
            day: "2026-12-23",
            sourceDeviceId: "device-a",
            pagesRead: 35,
            minutesRead: 40,
            updatedAt: now
        )
        let badgeDto = BadgeUnlockSyncDto(badgeId: "first_step", unlockedAt: now, updatedAt: now)
        let settingDto = SettingSyncDto(key: "dailyPageGoal", value: .int(30), updatedAt: now)

        let payload = SyncRequestPayload(
            deviceId: "device-a",
            since: nil,
            changes: [bookDto],
            lists: [listDto],
            sessions: [sessionDto],
            dailyLogs: [dailyDto],
            badgeUnlocks: [badgeDto],
            settings: [settingDto]
        )

        let encoded = try JSONCoders.iso8601Encoder.encode(payload)
        let decoded = try JSONCoders.iso8601Decoder.decode(SyncRequestPayload.self, from: encoded)

        XCTAssertEqual(decoded.changes, [bookDto])
        XCTAssertEqual(decoded.lists, [listDto])
        XCTAssertEqual(decoded.sessions, [sessionDto])
        XCTAssertEqual(decoded.dailyLogs, [dailyDto])
        XCTAssertEqual(decoded.badgeUnlocks, [badgeDto])
        XCTAssertEqual(decoded.settings, [settingDto])

        // Reconstruct Book from DTO and verify clearing extended fields works
        let restored = try XCTUnwrap(Book(syncDto: bookDto))
        XCTAssertEqual(restored.publisher, "Yapı Kredi Yayınları")
        XCTAssertEqual(restored.seriesNumber, "1.5")
        XCTAssertEqual(restored.quotes?.count, 1)

        let clearingDto = UserBookSyncDto(
            id: bookId.uuidString,
            title: book.title,
            authors: book.authors,
            status: ReadingStatus.reading.rawValue,
            updatedAt: now.addingTimeInterval(60),
            hasExtendedFields: true,
            finishedDate: nil,
            quotes: nil
        )
        restored.apply(clearingDto)
        XCTAssertNil(restored.finishedDate)
        XCTAssertNil(restored.quotes)
    }

    @MainActor
    func test_listMembership_touchesListUpdatedAt() throws {
        let container = try ModelContainer(
            for: Book.self, LibraryList.self, ReadingSession.self, DailyReadingLog.self, BadgeUnlock.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = container.mainContext
        let oldDate = Date(timeIntervalSince1970: 1_700_000_000)
        let list = LibraryList(name: "Okuma Listesi", updatedAt: oldDate)
        let book = Book(title: "Test", authors: ["Yazar"], updatedAt: oldDate)
        context.insert(list)
        context.insert(book)
        try context.save()

        ListMembership.add(book: book, to: list, in: context, syncEffects: { _ in })
        XCTAssertGreaterThan(list.updatedAt, oldDate)
        XCTAssertEqual(list.bookOrder, [book.id])

        let afterAdd = list.updatedAt
        list.touch(oldDate)
        ListMembership.remove(book: book, from: list, in: context, syncEffects: { _ in })
        XCTAssertGreaterThan(list.updatedAt, oldDate)
        XCTAssertGreaterThanOrEqual(list.updatedAt, afterAdd)
        XCTAssertTrue(list.bookOrder.isEmpty)
    }

    @MainActor
    func test_dailyLogs_twoSourceDevicesSumPerDay() throws {
        let container = try ModelContainer(
            for: DailyReadingLog.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = container.mainContext
        let cal = Calendar.current
        let day = cal.startOfDay(for: DateComponents(calendar: cal, year: 2026, month: 12, day: 23).date!)

        context.insert(DailyReadingLog(day: day, sourceDeviceId: "iphone-1", pagesRead: 25, minutesRead: 30))
        context.insert(DailyReadingLog(day: day, sourceDeviceId: "ipad-2", pagesRead: 40, minutesRead: 50))
        try context.save()

        let fetched = try context.fetch(FetchDescriptor<DailyReadingLog>())
        XCTAssertEqual(fetched.count, 2)
        let byDay = DailyGoalCalculator.pagesByDay(dailyLogs: fetched, calendar: cal)
        XCTAssertEqual(byDay[day], 65)
    }

    func test_reconcileFullSyncResponse_badgeEarliestUnlockedAtWins() async throws {
        let storeURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("ExpandedSyncScopeTests-\(UUID().uuidString).store")
        defer {
            try? FileManager.default.removeItem(at: storeURL)
            try? FileManager.default.removeItem(at: storeURL.appendingPathExtension("wal"))
            try? FileManager.default.removeItem(at: storeURL.appendingPathExtension("shm"))
        }

        let container = try ModelContainer(
            for: Book.self, LibraryList.self, ReadingSession.self, DailyReadingLog.self, BadgeUnlock.self,
            configurations: ModelConfiguration(url: storeURL)
        )
        let earlier = Date(timeIntervalSince1970: 1_750_000_000)
        let middle = Date(timeIntervalSince1970: 1_760_000_000)
        let later = Date(timeIntervalSince1970: 1_770_000_000)

        let seedContext = ModelContext(container)
        seedContext.insert(BadgeUnlock(badgeId: "first_step", unlockedAt: middle, updatedAt: middle))
        seedContext.insert(BadgeUnlock(badgeId: "marathoner", unlockedAt: earlier, updatedAt: earlier))
        try seedContext.save()

        let store = LibraryBackgroundStore(modelContainer: container)
        let response = SyncResponsePayload(
            serverTime: later,
            processedCount: 0,
            serverChanges: [],
            serverBadgeUnlocks: [
                BadgeUnlockSyncDto(badgeId: "first_step", unlockedAt: earlier, updatedAt: later),
                BadgeUnlockSyncDto(badgeId: "marathoner", unlockedAt: later, updatedAt: later)
            ]
        )
        _ = try await store.reconcileFullSyncResponse(response)

        let verifyContext = ModelContext(container)
        let unlocks = try verifyContext.fetch(FetchDescriptor<BadgeUnlock>())
        XCTAssertEqual(unlocks.first(where: { $0.badgeId == "first_step" })?.unlockedAt, earlier)
        XCTAssertEqual(unlocks.first(where: { $0.badgeId == "marathoner" })?.unlockedAt, earlier)
    }

    func test_syncedSettings_fingerprintDetectsEditsAndPreventsServerEcho() {
        let suiteName = "ExpandedSyncScopeTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        XCTAssertTrue(SyncedSettings.isAllowed("dailyPageGoal"))
        XCTAssertTrue(SyncedSettings.isAllowed("readingGoal_2026"))
        XCTAssertFalse(SyncedSettings.isAllowed("theme"))
        XCTAssertFalse(SyncedSettings.isAllowed("readingGoal_1800"))

        let t1 = Date(timeIntervalSince1970: 1_760_000_000)
        let t2 = Date(timeIntervalSince1970: 1_760_000_100)
        let t3 = Date(timeIntervalSince1970: 1_760_000_200)

        // Initial upload captures dailyPageGoal = 20 at t1
        defaults.set(20, forKey: "dailyPageGoal")
        let initial = SyncedSettings.buildDtos(since: nil, now: t1, userDefaults: defaults)
        XCTAssertEqual(initial.count, 1)
        XCTAssertEqual(initial[0].value, .int(20))

        // Unchanged value is skipped on next delta sync
        let unchanged = SyncedSettings.buildDtos(since: t1, now: t2, userDefaults: defaults)
        XCTAssertTrue(unchanged.isEmpty)

        // Direct @AppStorage / UserDefaults edit (no manual recordChange call) is detected via fingerprint
        defaults.set(35, forKey: "dailyPageGoal")
        let modified = SyncedSettings.buildDtos(since: t1, now: t2, userDefaults: defaults)
        XCTAssertEqual(modified.count, 1)
        XCTAssertEqual(modified[0].value, .int(35))
        XCTAssertEqual(modified[0].updatedAt, t2)

        // Older server setting does not overwrite newer local value
        let ignored = SyncedSettings.applyServerSettings(
            [SettingSyncDto(key: "dailyPageGoal", value: .int(99), updatedAt: t1)],
            userDefaults: defaults
        )
        XCTAssertEqual(ignored, 0)
        XCTAssertEqual(defaults.integer(forKey: "dailyPageGoal"), 35)

        // Newer server setting wins and updates fingerprint so it does not echo back on next sync
        let applied = SyncedSettings.applyServerSettings(
            [SettingSyncDto(key: "dailyPageGoal", value: .int(45), updatedAt: t3)],
            userDefaults: defaults
        )
        XCTAssertEqual(applied, 1)
        XCTAssertEqual(defaults.integer(forKey: "dailyPageGoal"), 45)

        let echoCheck = SyncedSettings.buildDtos(since: t3, now: t3.addingTimeInterval(30), userDefaults: defaults)
        XCTAssertTrue(echoCheck.isEmpty)
    }
}
