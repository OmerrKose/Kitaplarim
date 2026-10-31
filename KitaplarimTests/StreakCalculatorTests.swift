//
//  StreakCalculatorTests.swift
//  KitaplarimTests
//
//  Created by Ömer Köse on 31.10.2026.
//

import XCTest
@testable import Kitaplarim

final class StreakCalculatorTests: XCTestCase {

    private var calendar: Calendar!
    private var referenceDate: Date!

    override func setUp() {
        super.setUp()
        calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!

        // Fixed reference date: 2026-10-31 12:00:00 UTC
        var components = DateComponents()
        components.year = 2026
        components.month = 10
        components.day = 31
        components.hour = 12
        components.minute = 0
        components.second = 0
        referenceDate = calendar.date(from: components)!
    }

    override func tearDown() {
        calendar = nil
        referenceDate = nil
        super.tearDown()
    }

    // MARK: - Empty & Single Day Tests

    func test_emptyActiveDates_returnsZero() {
        let result = StreakCalculator.calculate(
            activeDates: [],
            calendar: calendar,
            referenceDate: referenceDate
        )

        XCTAssertEqual(result.currentStreak, 0)
        XCTAssertEqual(result.longestStreak, 0)
        XCTAssertFalse(result.isStreakActiveToday)
    }

    func test_readTodayOnly_returnsOne() {
        let result = StreakCalculator.calculate(
            activeDates: [referenceDate],
            calendar: calendar,
            referenceDate: referenceDate
        )

        XCTAssertEqual(result.currentStreak, 1)
        XCTAssertEqual(result.longestStreak, 1)
        XCTAssertTrue(result.isStreakActiveToday)
    }

    func test_readYesterdayOnly_maintainsActiveStreakOfOne() {
        let yesterday = calendar.date(byAdding: .day, value: -1, to: referenceDate)!
        let result = StreakCalculator.calculate(
            activeDates: [yesterday],
            calendar: calendar,
            referenceDate: referenceDate
        )

        // Reading yesterday means the streak is still alive even if not read yet today
        XCTAssertEqual(result.currentStreak, 1)
        XCTAssertEqual(result.longestStreak, 1)
        XCTAssertFalse(result.isStreakActiveToday)
    }

    // MARK: - Consecutive Days & Gap Tests

    func test_consecutiveDaysEndingToday_calculatesCorrectStreak() {
        // Active on: Today (Oct 31), Oct 30, Oct 29, Oct 28, Oct 27 (5 days)
        var dates = [referenceDate!]
        for daysAgo in 1...4 {
            dates.append(calendar.date(byAdding: .day, value: -daysAgo, to: referenceDate)!)
        }

        let result = StreakCalculator.calculate(
            activeDates: dates,
            calendar: calendar,
            referenceDate: referenceDate
        )

        XCTAssertEqual(result.currentStreak, 5)
        XCTAssertEqual(result.longestStreak, 5)
        XCTAssertTrue(result.isStreakActiveToday)
    }

    func test_consecutiveDaysEndingYesterday_maintainsStreak() {
        // Active on: Oct 30, Oct 29, Oct 28 (3 days ending yesterday, today Oct 31 not read)
        var dates = [Date]()
        for daysAgo in 1...3 {
            dates.append(calendar.date(byAdding: .day, value: -daysAgo, to: referenceDate)!)
        }

        let result = StreakCalculator.calculate(
            activeDates: dates,
            calendar: calendar,
            referenceDate: referenceDate
        )

        XCTAssertEqual(result.currentStreak, 3)
        XCTAssertEqual(result.longestStreak, 3)
        XCTAssertFalse(result.isStreakActiveToday)
    }

    func test_gapTwoDaysAgo_breaksCurrentStreak() {
        // Read on Oct 29 (2 days ago), but neither yesterday (Oct 30) nor today (Oct 31)
        let twoDaysAgo = calendar.date(byAdding: .day, value: -2, to: referenceDate)!
        let threeDaysAgo = calendar.date(byAdding: .day, value: -3, to: referenceDate)!

        let result = StreakCalculator.calculate(
            activeDates: [twoDaysAgo, threeDaysAgo],
            calendar: calendar,
            referenceDate: referenceDate
        )

        XCTAssertEqual(result.currentStreak, 0)
        XCTAssertEqual(result.longestStreak, 2)
        XCTAssertFalse(result.isStreakActiveToday)
    }

    func test_longestStreak_preservesHistoricLongestOverCurrent() {
        // Historic streak: 7 days (Oct 10 to Oct 16)
        // Gap from Oct 17 to Oct 29
        // Current streak: 2 days (Oct 30 and Oct 31)
        var dates = [referenceDate!] // Oct 31
        dates.append(calendar.date(byAdding: .day, value: -1, to: referenceDate)!) // Oct 30

        for offset in 15...21 {
            dates.append(calendar.date(byAdding: .day, value: -offset, to: referenceDate)!)
        }

        let result = StreakCalculator.calculate(
            activeDates: dates,
            calendar: calendar,
            referenceDate: referenceDate
        )

        XCTAssertEqual(result.currentStreak, 2)
        XCTAssertEqual(result.longestStreak, 7)
        XCTAssertTrue(result.isStreakActiveToday)
    }

    func test_multipleEntriesOnSameDay_countedAsSingleDay() {
        let todayMorning = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: referenceDate)!
        let todayEvening = calendar.date(bySettingHour: 21, minute: 30, second: 0, of: referenceDate)!

        let result = StreakCalculator.calculate(
            activeDates: [todayMorning, todayEvening],
            calendar: calendar,
            referenceDate: referenceDate
        )

        XCTAssertEqual(result.currentStreak, 1)
        XCTAssertEqual(result.longestStreak, 1)
    }

    // MARK: - Timezone Day Boundaries

    func test_timezoneDayBoundaries_respectsCustomCalendarTimeZone() {
        // 2026-10-31 22:30:00 UTC
        var utcComps = DateComponents()
        utcComps.year = 2026
        utcComps.month = 10
        utcComps.day = 31
        utcComps.hour = 22
        utcComps.minute = 30
        let dateAt2230UTC = calendar.date(from: utcComps)!

        // In Tokyo (+09:00), 22:30 UTC is 07:30 next day (Nov 1, 2026)
        var tokyoCalendar = Calendar(identifier: .gregorian)
        tokyoCalendar.timeZone = TimeZone(identifier: "Asia/Tokyo")!

        let tokyoRefDate = tokyoCalendar.date(from: {
            var c = DateComponents()
            c.year = 2026
            c.month = 11
            c.day = 1
            c.hour = 12
            return c
        }())!

        let tokyoResult = StreakCalculator.calculate(
            activeDates: [dateAt2230UTC],
            calendar: tokyoCalendar,
            referenceDate: tokyoRefDate
        )

        // In Tokyo, the date falls on Nov 1, which matches tokyoRefDate's day
        XCTAssertEqual(tokyoResult.currentStreak, 1)
        XCTAssertTrue(tokyoResult.isStreakActiveToday)

        // In New York (-04:00 EDT), 22:30 UTC is 18:30 on Oct 31, 2026
        var nyCalendar = Calendar(identifier: .gregorian)
        nyCalendar.timeZone = TimeZone(identifier: "America/New_York")!

        let nyRefDate = nyCalendar.date(from: {
            var c = DateComponents()
            c.year = 2026
            c.month = 10
            c.day = 31
            c.hour = 20
            return c
        }())!

        let nyResult = StreakCalculator.calculate(
            activeDates: [dateAt2230UTC],
            calendar: nyCalendar,
            referenceDate: nyRefDate
        )

        XCTAssertEqual(nyResult.currentStreak, 1)
        XCTAssertTrue(nyResult.isStreakActiveToday)
    }

    // MARK: - Active Dates Extractor

    func test_activeDatesExtractor_combinesLogsSessionsAndBooks() {
        let logDay = calendar.date(byAdding: .day, value: -1, to: referenceDate)!
        let log = DailyReadingLog(day: logDay, pagesRead: 25, minutesRead: 20)

        let session = ReadingSession(
            durationSeconds: 900,
            startPage: 10,
            endPage: 30
        )
        session.date = referenceDate

        let book = Book(
            title: "Test Book",
            authors: ["Author"],
            status: .read,
            finishedDate: calendar.date(byAdding: .day, value: -2, to: referenceDate)!
        )

        let extracted = StreakCalculator.activeDates(
            dailyLogs: [log],
            sessions: [session],
            books: [book]
        )

        XCTAssertEqual(extracted.count, 3)

        let streak = StreakCalculator.calculate(
            activeDates: extracted,
            calendar: calendar,
            referenceDate: referenceDate
        )

        // Today (session), Yesterday (log), 2 days ago (finished book) = 3 days streak!
        XCTAssertEqual(streak.currentStreak, 3)
        XCTAssertEqual(streak.longestStreak, 3)
        XCTAssertTrue(streak.isStreakActiveToday)
    }
}
