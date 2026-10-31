//
//  DailyGoalCalculatorTests.swift
//  KitaplarimTests
//
//  Created by Ömer Köse on 31.10.2026.
//

import XCTest
@testable import Kitaplarim

final class DailyGoalCalculatorTests: XCTestCase {

    private var calendar: Calendar!
    private var referenceDate: Date!

    override func setUp() {
        super.setUp()
        calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!

        var components = DateComponents()
        components.year = 2026
        components.month = 10
        components.day = 31
        components.hour = 12
        referenceDate = calendar.date(from: components)!
    }

    override func tearDown() {
        calendar = nil
        referenceDate = nil
        super.tearDown()
    }

    // MARK: - calculateProgress Tests

    func test_calculateProgress_whenGoalIsZero_isNotEnabled() {
        let progress = DailyGoalCalculator.calculateProgress(todayPages: 15, goal: 0)

        XCTAssertFalse(progress.isGoalEnabled)
        XCTAssertFalse(progress.isGoalAchieved)
        XCTAssertEqual(progress.todayPages, 15)
        XCTAssertEqual(progress.goal, 0)
        XCTAssertEqual(progress.fraction, 0)
        XCTAssertEqual(progress.percentage, 0)
        XCTAssertEqual(progress.remainingPages, 0)
    }

    func test_calculateProgress_whenPagesBelowGoal() {
        let progress = DailyGoalCalculator.calculateProgress(todayPages: 15, goal: 20)

        XCTAssertTrue(progress.isGoalEnabled)
        XCTAssertFalse(progress.isGoalAchieved)
        XCTAssertEqual(progress.todayPages, 15)
        XCTAssertEqual(progress.goal, 20)
        XCTAssertEqual(progress.fraction, 0.75, accuracy: 0.001)
        XCTAssertEqual(progress.percentage, 75)
        XCTAssertEqual(progress.remainingPages, 5)
    }

    func test_calculateProgress_whenPagesEqualGoal() {
        let progress = DailyGoalCalculator.calculateProgress(todayPages: 20, goal: 20)

        XCTAssertTrue(progress.isGoalEnabled)
        XCTAssertTrue(progress.isGoalAchieved)
        XCTAssertEqual(progress.todayPages, 20)
        XCTAssertEqual(progress.fraction, 1.0, accuracy: 0.001)
        XCTAssertEqual(progress.percentage, 100)
        XCTAssertEqual(progress.remainingPages, 0)
    }

    func test_calculateProgress_whenPagesExceedGoal_clampsFractionTo1() {
        let progress = DailyGoalCalculator.calculateProgress(todayPages: 50, goal: 20)

        XCTAssertTrue(progress.isGoalEnabled)
        XCTAssertTrue(progress.isGoalAchieved)
        XCTAssertEqual(progress.todayPages, 50)
        XCTAssertEqual(progress.fraction, 1.0)
        XCTAssertEqual(progress.percentage, 250)
        XCTAssertEqual(progress.remainingPages, 0)
    }

    func test_calculateProgress_handlesNegativeInputsSafely() {
        let progress = DailyGoalCalculator.calculateProgress(todayPages: -5, goal: -10)

        XCTAssertFalse(progress.isGoalEnabled)
        XCTAssertFalse(progress.isGoalAchieved)
        XCTAssertEqual(progress.todayPages, 0)
        XCTAssertEqual(progress.goal, 0)
    }

    // MARK: - todayPagesRead Tests

    func test_todayPagesRead_aggregatesLogsAndSessionsWithoutDuplication() {
        let log = DailyReadingLog(day: referenceDate, pagesRead: 30, minutesRead: 25)
        let session = ReadingSession(
            durationSeconds: 1200,
            startPage: 10,
            endPage: 30
        )
        session.date = referenceDate // 20 pages

        // When both log (30) and session (20) exist for today, max is taken to avoid double-counting
        let pages = DailyGoalCalculator.todayPagesRead(
            dailyLogs: [log],
            sessions: [session],
            calendar: calendar,
            referenceDate: referenceDate
        )

        XCTAssertEqual(pages, 30)
    }

    func test_todayPagesRead_ignoresOtherDays() {
        let yesterday = calendar.date(byAdding: .day, value: -1, to: referenceDate)!
        let yesterdayLog = DailyReadingLog(day: yesterday, pagesRead: 50, minutesRead: 40)

        let pages = DailyGoalCalculator.todayPagesRead(
            dailyLogs: [yesterdayLog],
            sessions: [],
            calendar: calendar,
            referenceDate: referenceDate
        )

        XCTAssertEqual(pages, 0)
    }

    // MARK: - last7DaysBars Tests

    func test_last7DaysBars_generatesSevenDaysEndingToday() {
        let yesterday = calendar.date(byAdding: .day, value: -1, to: referenceDate)!
        let threeDaysAgo = calendar.date(byAdding: .day, value: -3, to: referenceDate)!

        let log1 = DailyReadingLog(day: referenceDate, pagesRead: 25)
        let log2 = DailyReadingLog(day: yesterday, pagesRead: 20)
        let log3 = DailyReadingLog(day: threeDaysAgo, pagesRead: 10)

        let items = DailyGoalCalculator.last7DaysBars(
            dailyLogs: [log1, log2, log3],
            sessions: [],
            goal: 20,
            calendar: calendar,
            referenceDate: referenceDate
        )

        XCTAssertEqual(items.count, 7)

        // The last item must be today
        let todayItem = items.last!
        XCTAssertTrue(todayItem.isToday)
        XCTAssertEqual(todayItem.pages, 25)
        XCTAssertTrue(todayItem.isGoalMet)

        // The second to last item must be yesterday
        let yesterdayItem = items[items.count - 2]
        XCTAssertFalse(yesterdayItem.isToday)
        XCTAssertEqual(yesterdayItem.pages, 20)
        XCTAssertTrue(yesterdayItem.isGoalMet)

        // Earlier item with 0 pages
        let twoDaysAgoItem = items[items.count - 3]
        XCTAssertEqual(twoDaysAgoItem.pages, 0)
        XCTAssertFalse(twoDaysAgoItem.isGoalMet)
    }
}
