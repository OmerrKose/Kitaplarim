//
//  ReadingPaceEstimatorTests.swift
//  KitaplarimTests
//
//  Created by Ömer Köse on 31.10.2026.
//

import XCTest
@testable import Kitaplarim

final class ReadingPaceEstimatorTests: XCTestCase {

    private var calendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        cal.locale = Locale(identifier: "tr_TR")
        return cal
    }

    private var referenceDate: Date {
        var comps = DateComponents()
        comps.year = 2026
        comps.month = 10
        comps.day = 31 // Saturday, 31 October 2026
        comps.hour = 12
        return calendar.date(from: comps)!
    }

    private func dateOffset(days: Int) -> Date {
        calendar.date(byAdding: .day, value: days, to: calendar.startOfDay(for: referenceDate))!
    }

    // MARK: - Minimum 3 Data Days Requirement

    func test_estimate_returnsNilWhenLessThanThreeDataDays() {
        // Only 2 days of activity
        let logs: [(day: Date, pagesRead: Int)] = [
            (day: dateOffset(days: -1), pagesRead: 30),
            (day: dateOffset(days: 0), pagesRead: 20)
        ]

        let result = ReadingPaceEstimator.estimate(
            remainingPages: 100,
            dailyLogs: logs,
            referenceDate: referenceDate,
            calendar: calendar
        )

        XCTAssertNil(result, "ReadingPaceEstimator must return nil when fewer than 3 data days are present.")
    }

    func test_estimate_calculatesPaceWithThreeOrMoreDataDays() {
        // 3 days: 20, 30, 40 pages = 90 pages / 3 days = 30 pages/day
        let logs: [(day: Date, pagesRead: Int)] = [
            (day: dateOffset(days: -4), pagesRead: 20),
            (day: dateOffset(days: -2), pagesRead: 30),
            (day: dateOffset(days: 0), pagesRead: 40)
        ]

        let result = ReadingPaceEstimator.estimate(
            remainingPages: 150,
            dailyLogs: logs,
            referenceDate: referenceDate,
            calendar: calendar
        )

        XCTAssertNotNil(result)
        XCTAssertEqual(result?.pagesPerDay, 30.0)
        XCTAssertEqual(result?.remainingPages, 150)
        XCTAssertEqual(result?.estimatedDaysRemaining, 5) // 150 / 30 = 5 days
        XCTAssertEqual(result?.heroCardText, "~5 gün")
        // <= 7 days relative wording: "bu hafta"
        XCTAssertEqual(result?.readingCardText, "Bu hızla bu hafta bitirirsin · günde ~30 sayfa")
    }

    func test_estimate_ignoresLogsOutsideFourteenDayWindow() {
        // 2 days inside window (-1, -3), 1 day outside window (-15)
        let logs: [(day: Date, pagesRead: Int)] = [
            (day: dateOffset(days: -15), pagesRead: 50), // older than 14 days
            (day: dateOffset(days: -3), pagesRead: 25),
            (day: dateOffset(days: -1), pagesRead: 25)
        ]

        let result = ReadingPaceEstimator.estimate(
            remainingPages: 100,
            dailyLogs: logs,
            referenceDate: referenceDate,
            calendar: calendar
        )

        XCTAssertNil(result, "Logs outside the 14-day window should not count toward data days.")
    }

    // MARK: - Relative Wording (<= 7 days vs > 7 days)

    func test_wording_oneDayRemaining_saysYarin() {
        // 30 pages/day, remaining 20 pages -> ceil(20/30) = 1 day
        let logs: [(day: Date, pagesRead: Int)] = [
            (day: dateOffset(days: -3), pagesRead: 30),
            (day: dateOffset(days: -2), pagesRead: 30),
            (day: dateOffset(days: -1), pagesRead: 30)
        ]

        let result = ReadingPaceEstimator.estimate(
            remainingPages: 20,
            dailyLogs: logs,
            referenceDate: referenceDate,
            calendar: calendar
        )

        XCTAssertNotNil(result)
        XCTAssertEqual(result?.estimatedDaysRemaining, 1)
        XCTAssertEqual(result?.heroCardText, "~1 gün")
        XCTAssertEqual(result?.readingCardText, "Bu hızla yarın bitirirsin · günde ~30 sayfa")
    }

    func test_wording_moreThanSevenDays_formatsSpecificDateWithLocativeSuffix() {
        // 23 pages/day, remaining 322 pages -> 322 / 23 = 14 days
        // Reference is 31 October 2026 + 14 days = 14 November 2026 ("14 Kasım'da")
        let logs: [(day: Date, pagesRead: Int)] = [
            (day: dateOffset(days: -3), pagesRead: 23),
            (day: dateOffset(days: -2), pagesRead: 23),
            (day: dateOffset(days: -1), pagesRead: 23)
        ]

        let result = ReadingPaceEstimator.estimate(
            remainingPages: 322,
            dailyLogs: logs,
            referenceDate: referenceDate,
            calendar: calendar
        )

        XCTAssertNotNil(result)
        XCTAssertEqual(result?.estimatedDaysRemaining, 14)
        XCTAssertEqual(result?.heroCardText, "~14 gün")
        XCTAssertEqual(result?.readingCardText, "Bu hızla ~14 Kasım'da bitirirsin · günde ~23 sayfa")
    }

    // MARK: - ReadingSession Fallback

    func test_fallbackToReadingSessions_whenDailyLogsInsufficient() {
        let sessions: [(date: Date, pagesRead: Int)] = [
            (date: dateOffset(days: -5), pagesRead: 20),
            (date: dateOffset(days: -3), pagesRead: 20),
            (date: dateOffset(days: -1), pagesRead: 20)
        ]

        let result = ReadingPaceEstimator.estimate(
            remainingPages: 60,
            dailyLogs: [], // no daily logs
            sessions: sessions,
            referenceDate: referenceDate,
            calendar: calendar
        )

        XCTAssertNotNil(result)
        XCTAssertEqual(result?.pagesPerDay, 20.0)
        XCTAssertEqual(result?.estimatedDaysRemaining, 3)
        XCTAssertEqual(result?.heroCardText, "~3 gün")
        XCTAssertEqual(result?.readingCardText, "Bu hızla bu hafta bitirirsin · günde ~20 sayfa")
    }

    // MARK: - startedDate Fallback

    func test_fallbackToStartedDate_whenNoLogsOrSessions() {
        // Started 5 days ago (elapsed = 6 days inclusive), read 60 pages -> 10 sf/day
        let started = dateOffset(days: -5)
        let result = ReadingPaceEstimator.estimate(
            remainingPages: 100,
            dailyLogs: [],
            sessions: [],
            startedDate: started,
            pagesReadSinceStarted: 60,
            referenceDate: referenceDate,
            calendar: calendar
        )

        XCTAssertNotNil(result)
        XCTAssertEqual(result?.pagesPerDay, 10.0)
        XCTAssertEqual(result?.estimatedDaysRemaining, 10)
        XCTAssertEqual(result?.heroCardText, "~10 gün")
    }

    func test_fallbackToStartedDate_returnsNilIfLessThanThreeDaysElapsed() {
        // Started yesterday (elapsed = 2 days inclusive)
        let started = dateOffset(days: -1)
        let result = ReadingPaceEstimator.estimate(
            remainingPages: 100,
            dailyLogs: [],
            sessions: [],
            startedDate: started,
            pagesReadSinceStarted: 40,
            referenceDate: referenceDate,
            calendar: calendar
        )

        XCTAssertNil(result, "Fallback must return nil when fewer than 3 elapsed days have passed.")
    }

    func test_estimate_returnsNilWhenAlreadyFinished() {
        let logs: [(day: Date, pagesRead: Int)] = [
            (day: dateOffset(days: -3), pagesRead: 20),
            (day: dateOffset(days: -2), pagesRead: 20),
            (day: dateOffset(days: -1), pagesRead: 20)
        ]

        let result = ReadingPaceEstimator.estimate(
            remainingPages: 0,
            dailyLogs: logs,
            referenceDate: referenceDate,
            calendar: calendar
        )

        XCTAssertNil(result)
    }

    // MARK: - Turkish Month Suffix Formatting

    func test_formatTurkishDateWithSuffix_allMonths() {
        let expectedSuffixes = [
            (1, "Ocak'ta"),
            (2, "Şubat'ta"),
            (3, "Mart'ta"),
            (4, "Nisan'da"),
            (5, "Mayıs'ta"),
            (6, "Haziran'da"),
            (7, "Temmuz'da"),
            (8, "Ağustos'ta"),
            (9, "Eylül'de"),
            (10, "Ekim'de"),
            (11, "Kasım'da"),
            (12, "Aralık'ta")
        ]

        for (m, expected) in expectedSuffixes {
            var comps = DateComponents()
            comps.year = 2026
            comps.month = m
            comps.day = 14
            let date = calendar.date(from: comps)!
            let formatted = ReadingPaceEstimator.formatTurkishDateWithSuffix(date, calendar: calendar, referenceDate: referenceDate)
            XCTAssertEqual(formatted, "14 \(expected)")
        }
    }
}
