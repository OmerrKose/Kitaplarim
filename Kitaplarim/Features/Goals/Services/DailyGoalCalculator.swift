//
//  DailyGoalCalculator.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.10.2026.
//

import Foundation

public struct DailyGoalProgress: Equatable, Sendable {
    public let todayPages: Int
    public let goal: Int
    public let fraction: Double
    public let percentage: Int
    public let remainingPages: Int
    public let isGoalAchieved: Bool
    public let isGoalEnabled: Bool

    public init(
        todayPages: Int,
        goal: Int,
        fraction: Double,
        percentage: Int,
        remainingPages: Int,
        isGoalAchieved: Bool,
        isGoalEnabled: Bool
    ) {
        self.todayPages = todayPages
        self.goal = goal
        self.fraction = fraction
        self.percentage = percentage
        self.remainingPages = remainingPages
        self.isGoalAchieved = isGoalAchieved
        self.isGoalEnabled = isGoalEnabled
    }
}

public struct DailyPageBarItem: Identifiable, Equatable, Sendable {
    public var id: Date { date }
    public let date: Date
    public let dayLabel: String
    public let pages: Int
    public let isToday: Bool
    public let isGoalMet: Bool

    public init(
        date: Date,
        dayLabel: String,
        pages: Int,
        isToday: Bool,
        isGoalMet: Bool
    ) {
        self.date = date
        self.dayLabel = dayLabel
        self.pages = pages
        self.isToday = isToday
        self.isGoalMet = isGoalMet
    }
}

public enum DailyGoalCalculator: Sendable {

    /// Calculates daily goal progress, clamped fraction for ring, percentage, remaining pages, and achievement status.
    public static func calculateProgress(todayPages: Int, goal: Int) -> DailyGoalProgress {
        let isEnabled = goal > 0
        let clampedPages = max(0, todayPages)
        let effectiveGoal = max(0, goal)

        let fraction: Double
        let percentage: Int
        let remaining: Int
        let isAchieved: Bool

        if isEnabled {
            fraction = min(1.0, Double(clampedPages) / Double(effectiveGoal))
            percentage = Int((Double(clampedPages) / Double(effectiveGoal)) * 100)
            remaining = max(0, effectiveGoal - clampedPages)
            isAchieved = clampedPages >= effectiveGoal
        } else {
            fraction = 0
            percentage = 0
            remaining = 0
            isAchieved = false
        }

        return DailyGoalProgress(
            todayPages: clampedPages,
            goal: effectiveGoal,
            fraction: fraction,
            percentage: percentage,
            remainingPages: remaining,
            isGoalAchieved: isAchieved,
            isGoalEnabled: isEnabled
        )
    }

    /// Computes pages read per calendar day using max(dailyLog, readingSession) to avoid double counting.
    static func pagesByDay(
        dailyLogs: [DailyReadingLog] = [],
        sessions: [ReadingSession] = [],
        calendar: Calendar = .current
    ) -> [Date: Int] {
        var logMap = [Date: Int]()
        for log in dailyLogs {
            let day = calendar.startOfDay(for: log.day)
            logMap[day, default: 0] += max(0, log.pagesRead)
        }

        var sessionMap = [Date: Int]()
        for session in sessions {
            let day = calendar.startOfDay(for: session.date)
            sessionMap[day, default: 0] += max(0, session.pagesRead)
        }

        var result = [Date: Int]()
        for day in Set(logMap.keys).union(sessionMap.keys) {
            let pages = max(logMap[day] ?? 0, sessionMap[day] ?? 0)
            if pages > 0 {
                result[day] = pages
            }
        }
        return result
    }

    /// Computes today's total pages read across daily reading logs and reading sessions.
    static func todayPagesRead(
        dailyLogs: [DailyReadingLog] = [],
        sessions: [ReadingSession] = [],
        calendar: Calendar = .current,
        referenceDate: Date = Date()
    ) -> Int {
        let today = calendar.startOfDay(for: referenceDate)
        return pagesByDay(dailyLogs: dailyLogs, sessions: sessions, calendar: calendar)[today] ?? 0
    }

    /// Returns bar items for the last 7 calendar days (from (referenceDate - 6 days) to referenceDate).
    static func last7DaysBars(
        dailyLogs: [DailyReadingLog] = [],
        sessions: [ReadingSession] = [],
        goal: Int = 0,
        calendar: Calendar = .current,
        referenceDate: Date = Date()
    ) -> [DailyPageBarItem] {
        let today = calendar.startOfDay(for: referenceDate)
        let dayPages = pagesByDay(dailyLogs: dailyLogs, sessions: sessions, calendar: calendar)
        let dateFormatter = AppDateFormatters.turkishWeekdayAbbr

        var items = [DailyPageBarItem]()
        for offset in (0..<7).reversed() {
            guard let date = calendar.date(byAdding: .day, value: -offset, to: today) else { continue }
            let dayStart = calendar.startOfDay(for: date)
            let pages = dayPages[dayStart] ?? 0
            let label = dateFormatter.string(from: date).capitalized
            let isCurrentDay = (dayStart == today)
            let isMet = (goal > 0) && (pages >= goal)

            items.append(DailyPageBarItem(
                date: dayStart,
                dayLabel: label,
                pages: pages,
                isToday: isCurrentDay,
                isGoalMet: isMet
            ))
        }

        return items
    }
}
