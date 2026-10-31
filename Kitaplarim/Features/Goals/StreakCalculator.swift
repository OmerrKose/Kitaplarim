//
//  StreakCalculator.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.10.2026.
//

import Foundation

public struct StreakResult: Equatable, Sendable {
    public let currentStreak: Int
    public let longestStreak: Int
    public let isStreakActiveToday: Bool

    public init(currentStreak: Int, longestStreak: Int, isStreakActiveToday: Bool) {
        self.currentStreak = currentStreak
        self.longestStreak = longestStreak
        self.isStreakActiveToday = isStreakActiveToday
    }
}

public enum StreakCalculator: Sendable {

    /// Calculates current streak, longest streak, and whether reading was recorded today.
    /// Pure function with zero dependencies on persistence or UI.
    public static func calculate(
        activeDates: [Date],
        calendar: Calendar = .current,
        referenceDate: Date = Date()
    ) -> StreakResult {
        guard !activeDates.isEmpty else {
            return StreakResult(currentStreak: 0, longestStreak: 0, isStreakActiveToday: false)
        }

        // Normalize all active dates to the start of day in the provided calendar
        let normalizedDays = Set(activeDates.map { calendar.startOfDay(for: $0) })
        let sortedDays = normalizedDays.sorted()

        guard !sortedDays.isEmpty else {
            return StreakResult(currentStreak: 0, longestStreak: 0, isStreakActiveToday: false)
        }

        let today = calendar.startOfDay(for: referenceDate)
        guard let yesterday = calendar.date(byAdding: .day, value: -1, to: today) else {
            return StreakResult(currentStreak: 0, longestStreak: 0, isStreakActiveToday: false)
        }

        let isReadToday = normalizedDays.contains(today)
        let isReadYesterday = normalizedDays.contains(yesterday)

        // 1. Calculate Current Streak
        var currentStreak = 0
        if isReadToday {
            // Read today: streak ends today and counts consecutive days backwards
            currentStreak = 1
            var checkDate = today
            while let prevDay = calendar.date(byAdding: .day, value: -1, to: checkDate),
                  normalizedDays.contains(prevDay) {
                currentStreak += 1
                checkDate = prevDay
            }
        } else if isReadYesterday {
            // Not read today yet, but read yesterday: streak is still alive ending yesterday
            currentStreak = 1
            var checkDate = yesterday
            while let prevDay = calendar.date(byAdding: .day, value: -1, to: checkDate),
                  normalizedDays.contains(prevDay) {
                currentStreak += 1
                checkDate = prevDay
            }
        } else {
            // Neither today nor yesterday: streak is broken
            currentStreak = 0
        }

        // 2. Calculate Longest Streak across all history
        var longestStreak = 0
        var runningStreak = 1
        var previousDay = sortedDays[0]

        for currentDay in sortedDays.dropFirst() {
            if let expectedNext = calendar.date(byAdding: .day, value: 1, to: previousDay),
               expectedNext == currentDay {
                runningStreak += 1
            } else {
                longestStreak = max(longestStreak, runningStreak)
                runningStreak = 1
            }
            previousDay = currentDay
        }
        longestStreak = max(longestStreak, runningStreak)
        longestStreak = max(longestStreak, currentStreak)

        return StreakResult(
            currentStreak: currentStreak,
            longestStreak: longestStreak,
            isStreakActiveToday: isReadToday
        )
    }

    /// Convenience helper returning only the current streak integer.
    public static func calculateCurrentStreak(
        activeDates: [Date],
        calendar: Calendar = .current,
        referenceDate: Date = Date()
    ) -> Int {
        calculate(activeDates: activeDates, calendar: calendar, referenceDate: referenceDate).currentStreak
    }

    /// Extracts all active dates from available models (DailyReadingLog, ReadingSession, Book).
    static func activeDates(
        dailyLogs: [DailyReadingLog] = [],
        sessions: [ReadingSession] = [],
        books: [Book] = []
    ) -> [Date] {
        var dates = [Date]()
        for log in dailyLogs where (log.pagesRead > 0 || log.minutesRead > 0) {
            dates.append(log.day)
        }
        for session in sessions where (session.pagesRead > 0 || session.durationSeconds > 0) {
            dates.append(session.date)
        }
        for book in books {
            if let finished = book.finishedDate {
                dates.append(finished)
            }
            if let lastRead = book.lastReadDate {
                dates.append(lastRead)
            }
        }
        return dates
    }
}
