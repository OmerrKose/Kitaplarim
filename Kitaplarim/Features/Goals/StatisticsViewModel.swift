//
//  StatisticsViewModel.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.02.2026.
//

import SwiftUI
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
    let color: Color
    let books: [Book]

    static func == (lhs: GenreDistribution, rhs: GenreDistribution) -> Bool {
        lhs.name == rhs.name && lhs.count == rhs.count && lhs.color == rhs.color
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
    // Basic stats
    private(set) var totalBooks: Int = 0
    private(set) var readBooks: Int = 0
    private(set) var readingBooks: Int = 0
    private(set) var wantToReadBooks: Int = 0
    private(set) var didNotFinishBooks: Int = 0

    // Advanced analytics
    private(set) var totalPagesRead: Int = 0
    private(set) var currentYearFinishedBooks: Int = 0
    private(set) var currentYearPagesRead: Int = 0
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

    func update(from books: [Book]) {
        // Basic counts
        totalBooks = books.count
        let readList = books.filter { $0.status == .read }
        readBooks = readList.count
        readingBooks = books.filter { $0.status == .reading }.count
        wantToReadBooks = books.filter { $0.status == .wantToRead }.count
        didNotFinishBooks = books.filter { $0.status == .didNotFinish }.count

        // Total pages read calculation:
        totalPagesRead = books.reduce(0) { sum, book in
            if book.status == .read {
                return sum + (book.pageCount ?? 0)
            } else if book.status == .reading {
                return sum + (book.currentPage ?? 0)
            }
            return sum
        }

        // Current Year Finished Books & Pages
        let calendar = Calendar.current
        let yearBooks = readList.filter { book in
            guard let finishedDate = book.finishedDate else { return false }
            return calendar.component(.year, from: finishedDate) == selectedYear
        }
        currentYearFinishedBooks = yearBooks.count

        // Current Year Total Pages
        let yearFinishedPages = yearBooks.reduce(0) { $0 + ($1.pageCount ?? 0) }
        let currentYear = calendar.component(.year, from: Date())
        let activeReadingPagesThisYear = (selectedYear == currentYear) ? books.filter { $0.status == .reading }.reduce(0) { $0 + ($1.currentPage ?? 0) } : 0
        currentYearPagesRead = yearFinishedPages + activeReadingPagesThisYear

        // Monthly Breakdown for selected year
        let dateFormatter = DateFormatter()
        dateFormatter.locale = Locale.current
        let monthSymbols = dateFormatter.shortMonthSymbols ?? ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

        var monthlyBookMap = [Int: Int]()
        var monthlyPageMap = [Int: Int]()
        for month in 1...12 {
            monthlyBookMap[month] = 0
            monthlyPageMap[month] = 0
        }

        for book in yearBooks {
            if let finishedDate = book.finishedDate {
                let month = calendar.component(.month, from: finishedDate)
                monthlyBookMap[month, default: 0] += 1
                monthlyPageMap[month, default: 0] += (book.pageCount ?? 0)
            }
        }

        // If currently in selected year, add active reading pages to current month
        if selectedYear == currentYear {
            let thisMonth = calendar.component(.month, from: Date())
            monthlyPageMap[thisMonth, default: 0] += activeReadingPagesThisYear
        }

        monthlyCounts = (1...12).map { month in
            let symbol = monthSymbols[month - 1].capitalized
            return MonthlyReadingCount(month: month, monthName: symbol, count: monthlyBookMap[month] ?? 0)
        }

        monthlyPageCounts = (1...12).map { month in
            let symbol = monthSymbols[month - 1].capitalized
            return MonthlyPageCount(month: month, monthName: symbol, pages: monthlyPageMap[month] ?? 0)
        }

        // Top Genres / Categories
        // Prefer books read in the selected year, but fall back to all read books if none in this year
        let booksForGenres = yearBooks.isEmpty ? readList : yearBooks
        var categoryMap = [String: [Book]]()
        for book in booksForGenres {
            let categories = !book.safeCategories.isEmpty ? book.safeCategories : (book.genre.map { [$0] } ?? [])
            for category in categories {
                let trimmed = category.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty else { continue }
                if !(categoryMap[trimmed]?.contains(where: { $0.id == book.id }) ?? false) {
                    categoryMap[trimmed, default: []].append(book)
                }
            }
        }

        let palette: [Color] = [.indigo, .purple, .teal, .blue, .orange, .pink, .green, .mint]
        var colorIndex = 0
        topGenres = categoryMap.sorted(by: {
            if $0.value.count != $1.value.count {
                return $0.value.count > $1.value.count
            }
            return $0.key.localizedCompare($1.key) == .orderedAscending
        })
        .prefix(5)
        .map { key, bookList in
            let color = palette[colorIndex % palette.count]
            colorIndex += 1
            return GenreDistribution(name: key, count: bookList.count, color: color, books: bookList)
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
        for stars in 1...5 {
            ratingMap[stars] = 0
        }
        for book in readList {
            if let rating = book.rating, rating >= 1 && rating <= 5 {
                ratingMap[rating, default: 0] += 1
            }
        }
        ratingDistribution = (1...5).map { stars in
            RatingDistribution(stars: stars, count: ratingMap[stars] ?? 0)
        }

        // Update Badges
        badges = Badge.allBadges(for: books)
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

    // Fraction helpers
    var readFraction: Double {
        totalBooks > 0 ? Double(readBooks) / Double(totalBooks) : 0
    }
    var readingFraction: Double {
        totalBooks > 0 ? Double(readingBooks) / Double(totalBooks) : 0
    }
    var wantFraction: Double {
        totalBooks > 0 ? Double(wantToReadBooks) / Double(totalBooks) : 0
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

    var mostProductiveMonth: MonthlyReadingCount? {
        monthlyCounts.filter { $0.count > 0 }.max(by: { $0.count < $1.count })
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

    // Goal calculation helper
    func goalStatusText(current: Int, target: Int) -> String {
        guard target > 0 else { return "Hedef Belirlenmedi" }
        let progressFraction = Double(current) / Double(target)
        let currentMonth = Calendar.current.component(.month, from: Date())
        let expectedFraction = Double(currentMonth) / 12.0

        if progressFraction >= 1.0 {
            return "Hedef Tamamlandı! 🎉"
        } else if progressFraction >= expectedFraction {
            return "Harika İlerliyorsun 🚀"
        } else if progressFraction >= expectedFraction * 0.7 {
            return "Hedefe Yakın 📈"
        } else {
            return "Vites Artırma Zamanı 📖"
        }
    }
}
