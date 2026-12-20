//
//  ReadingPaceEstimator.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.10.2026.
//

import Foundation

public struct ReadingPaceEstimate: Equatable {
    public let pagesPerDay: Double
    public let remainingPages: Int
    public let estimatedDaysRemaining: Int
    public let estimatedCompletionDate: Date
    public let readingCardText: String
    public let heroCardText: String

    public init(
        pagesPerDay: Double,
        remainingPages: Int,
        estimatedDaysRemaining: Int,
        estimatedCompletionDate: Date,
        readingCardText: String,
        heroCardText: String
    ) {
        self.pagesPerDay = pagesPerDay
        self.remainingPages = remainingPages
        self.estimatedDaysRemaining = estimatedDaysRemaining
        self.estimatedCompletionDate = estimatedCompletionDate
        self.readingCardText = readingCardText
        self.heroCardText = heroCardText
    }
}

public enum ReadingPaceEstimator {
    /// Minimum distinct reading activity days required to calculate a valid pace estimate.
    public static let minimumDataDays: Int = 3

    /// Activity window in days for recent reading pace.
    public static let activityWindowDays: Int = 14

    /// Pure estimator calculation using raw data records.
    public static func estimate(
        remainingPages: Int,
        dailyLogs: [(day: Date, pagesRead: Int)] = [],
        sessions: [(date: Date, pagesRead: Int)] = [],
        startedDate: Date? = nil,
        pagesReadSinceStarted: Int? = nil,
        referenceDate: Date = Date(),
        calendar: Calendar = .current
    ) -> ReadingPaceEstimate? {
        guard remainingPages > 0 else { return nil }

        let today = calendar.startOfDay(for: referenceDate)
        guard let windowStart = calendar.date(byAdding: .day, value: -(activityWindowDays - 1), to: today) else {
            return nil
        }
        let endOfToday = calendar.date(byAdding: .day, value: 1, to: today) ?? today

        var computedPace: Double?

        // 1. Primary: DailyReadingLog activity in the last 14 days
        var dailyLogsByDay: [Date: Int] = [:]
        for log in dailyLogs {
            let logDay = calendar.startOfDay(for: log.day)
            if logDay >= windowStart && logDay <= today && log.pagesRead > 0 {
                dailyLogsByDay[logDay, default: 0] += log.pagesRead
            }
        }

        if dailyLogsByDay.count >= minimumDataDays {
            let totalPages = dailyLogsByDay.values.reduce(0, +)
            computedPace = Double(totalPages) / Double(dailyLogsByDay.count)
        }

        // 2. Secondary: ReadingSession history in the last 14 days
        if computedPace == nil {
            var sessionsByDay: [Date: Int] = [:]
            for session in sessions {
                if session.date >= windowStart && session.date < endOfToday && session.pagesRead > 0 {
                    let sessionDay = calendar.startOfDay(for: session.date)
                    sessionsByDay[sessionDay, default: 0] += session.pagesRead
                }
            }
            if sessionsByDay.count >= minimumDataDays {
                let totalPages = sessionsByDay.values.reduce(0, +)
                computedPace = Double(totalPages) / Double(sessionsByDay.count)
            }
        }

        // 3. Fallback: pages read since startedDate / days elapsed
        if computedPace == nil,
           let started = startedDate,
           let pages = pagesReadSinceStarted,
           pages > 0 {
            let startDay = calendar.startOfDay(for: started)
            let elapsedDays = (calendar.dateComponents([.day], from: startDay, to: today).day ?? 0) + 1
            if elapsedDays >= minimumDataDays {
                computedPace = Double(pages) / Double(elapsedDays)
            }
        }

        guard let pace = computedPace, pace > 0 else {
            return nil
        }

        let daysRemaining = max(1, Int(ceil(Double(remainingPages) / pace)))
        let completionDate = calendar.date(byAdding: .day, value: daysRemaining, to: today) ?? today
        let roundedPace = max(1, Int(round(pace)))

        let readingCardText: String
        let heroCardText = "~\(daysRemaining) gün"

        if daysRemaining == 1 {
            readingCardText = "Bu hızla yarın bitirirsin · günde ~\(roundedPace.formatted(.number)) sayfa"
        } else if daysRemaining <= 7 {
            readingCardText = "Bu hızla bu hafta bitirirsin · günde ~\(roundedPace.formatted(.number)) sayfa"
        } else {
            let dateStr = formatTurkishDateWithSuffix(completionDate, calendar: calendar, referenceDate: today)
            readingCardText = "Bu hızla ~\(dateStr) bitirirsin · günde ~\(roundedPace.formatted(.number)) sayfa"
        }

        return ReadingPaceEstimate(
            pagesPerDay: pace,
            remainingPages: remainingPages,
            estimatedDaysRemaining: daysRemaining,
            estimatedCompletionDate: completionDate,
            readingCardText: readingCardText,
            heroCardText: heroCardText
        )
    }

    /// Convenience estimator for a Book instance and DailyReadingLog records.
    static func estimate(
        book: Book,
        dailyLogs: [DailyReadingLog] = [],
        referenceDate: Date = Date(),
        calendar: Calendar = .current
    ) -> ReadingPaceEstimate? {
        guard let total = book.pageCount, total > 0 else { return nil }
        let current = book.currentPage ?? 0
        let remaining = total - current
        guard remaining > 0 else { return nil }

        let logsData = dailyLogs.map { (day: $0.day, pagesRead: $0.pagesRead) }
        let sessionsData = book.safeSessions.map { (date: $0.date, pagesRead: $0.pagesRead) }

        let fallbackStarted = book.startedDate ?? book.safeSessions.map(\.date).min()
        let fallbackPages = current > 0 ? current : nil

        return estimate(
            remainingPages: remaining,
            dailyLogs: logsData,
            sessions: sessionsData,
            startedDate: fallbackStarted,
            pagesReadSinceStarted: fallbackPages,
            referenceDate: referenceDate,
            calendar: calendar
        )
    }

    /// Formats a target date with Turkish month name and appropriate locative suffix ('da / 'de / 'ta / 'te).
    public static func formatTurkishDateWithSuffix(_ date: Date, calendar: Calendar, referenceDate: Date) -> String {
        let day = calendar.component(.day, from: date)
        let month = calendar.component(.month, from: date)
        let year = calendar.component(.year, from: date)
        let refYear = calendar.component(.year, from: referenceDate)

        let monthEntries: [Int: (name: String, suffix: String)] = [
            1: ("Ocak", "'ta"),
            2: ("Şubat", "'ta"),
            3: ("Mart", "'ta"),
            4: ("Nisan", "'da"),
            5: ("Mayıs", "'ta"),
            6: ("Haziran", "'da"),
            7: ("Temmuz", "'da"),
            8: ("Ağustos", "'ta"),
            9: ("Eylül", "'de"),
            10: ("Ekim", "'de"),
            11: ("Kasım", "'da"),
            12: ("Aralık", "'ta")
        ]

        guard let entry = monthEntries[month] else {
            return "\(day).\(month)"
        }

        if year != refYear {
            return "\(day) \(entry.name) \(year)'de"
        } else {
            return "\(day) \(entry.name)\(entry.suffix)"
        }
    }
}
