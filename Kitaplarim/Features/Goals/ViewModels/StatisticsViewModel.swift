//
//  StatisticsViewModel.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.02.2026.
//

import Foundation
import Observation

struct MonthlyReadingCount: Identifiable, Equatable {
    var id: Int { month }
    let month: Int           // 1..12
    let monthName: String    // "Oca", "Şub", etc.
    let count: Int           // Number of books finished in that month
}

struct MonthlyPageCount: Identifiable, Equatable {
    var id: Int { month }
    let month: Int           // 1..12
    let monthName: String    // "Oca", "Şub", etc.
    let pages: Int           // Number of pages read in that month
}

struct GenreDistribution: Identifiable, Equatable {
    var id: String { name }
    let name: String
    let count: Int
    let paletteIndex: Int
    let books: [Book]

    static func == (lhs: GenreDistribution, rhs: GenreDistribution) -> Bool {
        lhs.name == rhs.name && lhs.count == rhs.count && lhs.paletteIndex == rhs.paletteIndex
    }
}

struct RatingDistribution: Identifiable, Equatable {
    var id: Int { stars }
    let stars: Int
    let count: Int
}

struct AuthorDistribution: Identifiable, Equatable {
    var id: String { name }
    let name: String
    let count: Int
}

@Observable
final class StatisticsViewModel {
    // Year summary
    private(set) var currentYearFinishedBooks: Int = 0
    private(set) var currentYearPagesRead: Int = 0

    // Analytics
    private(set) var monthlyCounts: [MonthlyReadingCount] = []
    private(set) var monthlyPageCounts: [MonthlyPageCount] = []
    private(set) var topGenres: [GenreDistribution] = []
    private(set) var ratingDistribution: [RatingDistribution] = []
    private(set) var badges: [Badge] = []
    private(set) var topAuthors: [AuthorDistribution] = []

    // Streak & Daily Goal
    private(set) var todayPages: Int = 0
    private(set) var streakResult: StreakResult = StreakResult(currentStreak: 0, longestStreak: 0, isStreakActiveToday: false)
    private(set) var last7DaysBars: [DailyPageBarItem] = []
    private(set) var dailyGoalProgress: DailyGoalProgress = DailyGoalCalculator.calculateProgress(todayPages: 0, goal: 0)

    // Selected year for analytics dashboard
    var selectedYear: Int = Calendar.current.component(.year, from: Date())

    /// Refreshes the selected year's finished-book and page totals (all the library dashboard shows).
    func updateYearSummary(from books: [Book]) {
        let yearBooks = finishedBooksInSelectedYear(books)
        currentYearFinishedBooks = yearBooks.count
        currentYearPagesRead = yearBooks.reduce(0) { $0 + ($1.pageCount ?? 0) } + activeReadingPagesThisYear(books)
    }

    /// Refreshes the monthly charts, top genres and authors, rating distribution and badges.
    func updateAnalytics(from books: [Book]) {
        let calendar = Calendar.current
        let readList = books.filter { $0.status == .read }
        let yearBooks = finishedBooksInSelectedYear(books)

        // Monthly Breakdown for selected year
        let monthSymbols = calendar.shortMonthSymbols
        var monthlyBookMap = [Int: Int]()
        var monthlyPageMap = [Int: Int]()
        for book in yearBooks {
            if let finishedDate = book.finishedDate {
                let month = calendar.component(.month, from: finishedDate)
                monthlyBookMap[month, default: 0] += 1
                monthlyPageMap[month, default: 0] += (book.pageCount ?? 0)
            }
        }
        // Pages of books in progress count toward the current month (zero unless the selected year is this year).
        monthlyPageMap[calendar.component(.month, from: Date()), default: 0] += activeReadingPagesThisYear(books)

        monthlyCounts = (1...12).map { month in
            MonthlyReadingCount(month: month, monthName: monthSymbols[month - 1].capitalized, count: monthlyBookMap[month] ?? 0)
        }
        monthlyPageCounts = (1...12).map { month in
            MonthlyPageCount(month: month, monthName: monthSymbols[month - 1].capitalized, pages: monthlyPageMap[month] ?? 0)
        }

        // Top Genres / Categories
        // Prefer books read in the selected year, but fall back to all read books if none in this year
        let booksForGenres = yearBooks.isEmpty ? readList : yearBooks
        var categoryMap = [String: [Book]]()
        var categoryBookIDs = [String: Set<UUID>]()
        for book in booksForGenres {
            let categories = !book.safeCategories.isEmpty ? book.safeCategories : (book.genre.map { [$0] } ?? [])
            for category in categories {
                let trimmed = category.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty else { continue }
                if categoryBookIDs[trimmed, default: []].insert(book.id).inserted {
                    categoryMap[trimmed, default: []].append(book)
                }
            }
        }

        topGenres = categoryMap.sorted(by: {
            if $0.value.count != $1.value.count {
                return $0.value.count > $1.value.count
            }
            return $0.key.localizedCompare($1.key) == .orderedAscending
        })
        .prefix(5)
        .enumerated()
        .map { index, entry in
            GenreDistribution(name: entry.key, count: entry.value.count, paletteIndex: index, books: entry.value)
        }

        // Top Authors (deterministic ordering: count desc, then name localizedCompare asc)
        var authorMap = [String: Int]()
        for book in books {
            for author in book.authors {
                let trimmed = author.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty {
                    authorMap[trimmed, default: 0] += 1
                }
            }
        }
        topAuthors = authorMap
            .map { AuthorDistribution(name: $0.key, count: $0.value) }
            .sorted {
                if $0.count != $1.count {
                    return $0.count > $1.count
                }
                return $0.name.localizedCompare($1.name) == .orderedAscending
            }
            .prefix(5)
            .map { $0 }

        // Rating Distribution (1 to 5 stars)
        var ratingMap = [Int: Int]()
        for book in readList {
            if let rating = book.rating, rating >= 1 && rating <= 5 {
                ratingMap[rating, default: 0] += 1
            }
        }
        ratingDistribution = (1...5).map { stars in
            RatingDistribution(stars: stars, count: ratingMap[stars] ?? 0)
        }

        badges = Badge.allBadges(for: books)
    }

    /// Read books finished in `selectedYear`, in input order.
    private func finishedBooksInSelectedYear(_ books: [Book]) -> [Book] {
        let calendar = Calendar.current
        return books.filter { book in
            guard book.status == .read, let finishedDate = book.finishedDate else { return false }
            return calendar.component(.year, from: finishedDate) == selectedYear
        }
    }

    /// Current pages of books in progress, counted only when `selectedYear` is the current year.
    private func activeReadingPagesThisYear(_ books: [Book]) -> Int {
        guard selectedYear == Calendar.current.component(.year, from: Date()) else { return 0 }
        return books.filter { $0.status == .reading }.reduce(0) { $0 + ($1.currentPage ?? 0) }
    }

    func updateDailyAndStreak(
        dailyLogs: [DailyReadingLog],
        sessions: [ReadingSession],
        books: [Book],
        dailyGoal: Int
    ) {
        let activeDates = StreakCalculator.activeDates(
            dailyLogs: dailyLogs,
            sessions: sessions,
            books: books
        )
        self.streakResult = StreakCalculator.calculate(activeDates: activeDates)
        self.todayPages = DailyGoalCalculator.todayPagesRead(
            dailyLogs: dailyLogs,
            sessions: sessions
        )
        self.dailyGoalProgress = DailyGoalCalculator.calculateProgress(
            todayPages: self.todayPages,
            goal: dailyGoal
        )
        self.last7DaysBars = DailyGoalCalculator.last7DaysBars(
            dailyLogs: dailyLogs,
            sessions: sessions,
            goal: dailyGoal
        )
    }

    // Analytics & Habit Metrics
    var averageBookPages: Int {
        guard currentYearFinishedBooks > 0 else { return 0 }
        return currentYearPagesRead / currentYearFinishedBooks
    }

    var averageBooksPerMonth: Double {
        let calendar = Calendar.current
        let currentYear = calendar.component(.year, from: Date())
        let monthsElapsed = (selectedYear == currentYear) ? max(1, calendar.component(.month, from: Date())) : 12
        return Double(currentYearFinishedBooks) / Double(monthsElapsed)
    }

    var averageRating: Double {
        let rated = ratingDistribution.reduce(0) { $0 + $1.count }
        guard rated > 0 else { return 0 }
        let totalStars = ratingDistribution.reduce(0) { $0 + ($1.stars * $1.count) }
        return Double(totalStars) / Double(rated)
    }

    var totalRatedBooksCount: Int {
        ratingDistribution.reduce(0) { $0 + $1.count }
    }

    /// Goal status line: neutral/encouraging pace message without blaming new readers (T-26 A2).
    func goalStatusText(current: Int, target: Int, now: Date = Date()) -> String {
        guard target > 0 else { return "Hedef Belirlenmedi" }
        guard current < target else { return "Hedef Tamamlandı" }
        let remaining = target - current
        if current == 0 {
            return "Hedefe \(remaining) kitap kaldı"
        }
        let month = Calendar.current.component(.month, from: now)
        let expected = Int((Double(target) * Double(month) / 12.0).rounded(.up))
        let difference = current - expected
        if difference > 0 { return "Planın \(difference) kitap önündesin" }
        if difference == 0 { return "Plana göre tam yerindesin" }
        let monthsLeft = max(1, 13 - month)
        if monthsLeft == 1 {
            return "Yıl sonuna \(remaining) kitap kaldı"
        }
        let perMonth = max(1, Int((Double(remaining) / Double(monthsLeft)).rounded(.up)))
        return "Hedefe \(remaining) kitap kaldı · ayda ~\(perMonth) kitap"
    }
}
