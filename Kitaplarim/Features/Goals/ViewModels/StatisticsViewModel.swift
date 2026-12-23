//
//  StatisticsViewModel.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.02.2026.
//

import Foundation
import Observation
import SwiftData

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
    let books: [Book]

    static func == (lhs: AuthorDistribution, rhs: AuthorDistribution) -> Bool {
        lhs.name == rhs.name && lhs.count == rhs.count && lhs.books.map(\.id) == rhs.books.map(\.id)
    }
}

enum StatisticsBreakdown: Hashable {
    case pages
    case finished
    case ratings(scrollTo: Int? = nil)
    case genres(scrollTo: String? = nil)
    case authors(scrollTo: String? = nil)

    var navigationTitle: String {
        switch self {
        case .pages: return "Okunan Sayfalar"
        case .finished: return "Tamamlanan Kitaplar"
        case .ratings: return "Değerlendirmeler"
        case .genres: return "Türler"
        case .authors: return "Yazarlar"
        }
    }
}

struct BreakdownBook: Identifiable {
    var id: UUID { book.id }
    let book: Book
    let value: Int?
    let valueText: String
    let subtitle: String?
    let ratio: Double?
    let percentageText: String?
}

struct BreakdownGroup: Identifiable {
    let id: String
    let title: String
    let subtitle: String?
    let books: [BreakdownBook]
}

enum ReadingRoute: Hashable {
    case statistics
    case badges
    case breakdown(StatisticsBreakdown)
    case book(Book)
}

enum PageSeriesSource: Equatable {
    case readingLogs
    case finishMonth

    var subtitleText: String {
        switch self {
        case .readingLogs: return "Okuma kayıtlarından"
        case .finishMonth: return "Bitirme ayına göre"
        }
    }
}

struct CumulativeMonthPoint: Identifiable, Equatable {
    var id: Int { month }
    let month: Int
    let monthName: String
    let monthlyBooks: Int
    let cumulativeBooks: Int
    let monthlyPages: Int
    let cumulativePages: Int
}

struct CumulativeYearComparison: Equatable {
    let selectedYear: Int
    let previousYear: Int
    let currentSeries: [CumulativeMonthPoint]
    let previousSeries: [CumulativeMonthPoint]
    let pageSource: PageSeriesSource
    let previousPageSource: PageSeriesSource?

    var hasPreviousYearData: Bool { !previousSeries.isEmpty }

    func canComparePreviousYear(for metric: DashboardChartMetric) -> Bool {
        guard hasPreviousYearData else { return false }
        switch metric {
        case .books:
            return true
        case .pages:
            return previousPageSource == pageSource
        }
    }

    func comparisonSummary(for metric: DashboardChartMetric) -> String? {
        guard canComparePreviousYear(for: metric), let latest = currentSeries.last else { return nil }
        guard let prevPoint = previousSeries.first(where: { $0.month == latest.month }) else { return nil }
        let currentVal = metric == .books ? latest.cumulativeBooks : latest.cumulativePages
        let prevVal = metric == .books ? prevPoint.cumulativeBooks : prevPoint.cumulativePages
        let diff = currentVal - prevVal
        let unit = metric == .books ? "kitap" : "sayfa"
        if diff > 0 {
            return "Geçen yılın \(diff.formatted(.number)) \(unit) önündesin"
        } else if diff < 0 {
            return "Geçen yılın \((-diff).formatted(.number)) \(unit) gerisindesin"
        } else {
            return "Geçen yılla aynı yerdesin"
        }
    }
}

@Observable
final class StatisticsViewModel {
    // Year summary
    private(set) var currentYearFinishedBooks: Int = 0
    private(set) var currentYearPagesRead: Int = 0

    // Analytics
    private(set) var monthlyCounts: [MonthlyReadingCount] = []
    private(set) var monthlyPageCounts: [MonthlyPageCount] = []
    private(set) var cumulativeComparison = CumulativeYearComparison(
        selectedYear: Calendar.current.component(.year, from: Date()),
        previousYear: Calendar.current.component(.year, from: Date()) - 1,
        currentSeries: [],
        previousSeries: [],
        pageSource: .finishMonth,
        previousPageSource: nil
    )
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
    func updateAnalytics(
        from books: [Book],
        dailyLogs: [DailyReadingLog] = [],
        sessions: [ReadingSession] = []
    ) {
        let calendar = Calendar.current
        let yearBooks = finishedBooksInSelectedYear(books)

        // Monthly breakdown for selected year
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
        // Pages of books in progress count toward the current month when selectedYear is this year.
        monthlyPageMap[calendar.component(.month, from: Date()), default: 0] += activeReadingPagesThisYear(books)

        monthlyCounts = (1...12).map { month in
            MonthlyReadingCount(month: month, monthName: monthSymbols[month - 1].capitalized, count: monthlyBookMap[month] ?? 0)
        }
        monthlyPageCounts = (1...12).map { month in
            MonthlyPageCount(month: month, monthName: monthSymbols[month - 1].capitalized, pages: monthlyPageMap[month] ?? 0)
        }
        cumulativeComparison = cumulativeSeries(
            for: selectedYear,
            books: books,
            dailyLogs: dailyLogs,
            sessions: sessions
        )

        // Top genres strictly from selected year finished books (no all-time fallback)
        var categoryMap = [String: [Book]]()
        var categoryBookIDs = [String: Set<UUID>]()
        for book in yearBooks {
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

        // Top authors strictly from selected year finished books
        var authorMap = [String: [Book]]()
        var authorBookIDs = [String: Set<UUID>]()
        for book in yearBooks {
            for author in book.authors {
                let trimmed = author.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty else { continue }
                if authorBookIDs[trimmed, default: []].insert(book.id).inserted {
                    authorMap[trimmed, default: []].append(book)
                }
            }
        }
        topAuthors = authorMap
            .map { AuthorDistribution(name: $0.key, count: $0.value.count, books: $0.value) }
            .sorted {
                if $0.count != $1.count {
                    return $0.count > $1.count
                }
                return $0.name.localizedCompare($1.name) == .orderedAscending
            }
            .prefix(5)
            .map { $0 }

        // Rating distribution strictly from selected year finished books
        var ratingMap = [Int: Int]()
        for book in yearBooks {
            if let rating = book.rating, rating >= 1 && rating <= 5 {
                ratingMap[rating, default: 0] += 1
            }
        }
        ratingDistribution = (1...5).map { stars in
            RatingDistribution(stars: stars, count: ratingMap[stars] ?? 0)
        }

        badges = Badge.allBadges(for: books)
    }

    /// Produces grouped book lists for any statistics breakdown screen scoped to `selectedYear`.
    func breakdown(_ kind: StatisticsBreakdown, books: [Book], now: Date = Date()) -> [BreakdownGroup] {
        let calendar = Calendar.current
        let currentYear = calendar.component(.year, from: now)
        let yearBooks = finishedBooksInSelectedYear(books)

        switch kind {
        case .pages:
            var contributors: [(book: Book, pages: Int, isReading: Bool)] = []
            var missingPageBooks: [Book] = []

            for book in yearBooks {
                if let pages = book.pageCount, pages > 0 {
                    contributors.append((book, pages, false))
                } else {
                    missingPageBooks.append(book)
                }
            }

            if selectedYear == currentYear {
                for book in books where book.status == .reading {
                    if let current = book.currentPage, current > 0 {
                        contributors.append((book, current, true))
                    }
                }
            }

            contributors.sort {
                if $0.pages != $1.pages { return $0.pages > $1.pages }
                return $0.book.title.localizedCompare($1.book.title) == .orderedAscending
            }

            let totalPages = contributors.reduce(0) { $0 + $1.pages }
            var groups: [BreakdownGroup] = []

            if !contributors.isEmpty {
                let items = contributors.map { entry in
                    let ratio = totalPages > 0 ? Double(entry.pages) / Double(totalPages) : 0
                    let pct = Int((ratio * 100).rounded())
                    return BreakdownBook(
                        book: entry.book,
                        value: entry.pages,
                        valueText: "\(entry.pages.formatted(.number)) sayfa",
                        subtitle: entry.isReading ? "devam ediyor" : nil,
                        ratio: ratio,
                        percentageText: "%\(pct)"
                    )
                }
                groups.append(BreakdownGroup(
                    id: "pages",
                    title: "Toplam \(totalPages.formatted(.number)) sayfa",
                    subtitle: "\(items.count) kitap",
                    books: items
                ))
            }

            if !missingPageBooks.isEmpty {
                let missingItems = missingPageBooks
                    .sorted { $0.title.localizedCompare($1.title) == .orderedAscending }
                    .map { book in
                        BreakdownBook(
                            book: book,
                            value: 0,
                            valueText: "0 sayfa",
                            subtitle: nil,
                            ratio: nil,
                            percentageText: nil
                        )
                    }
                groups.append(BreakdownGroup(
                    id: "missing_pages",
                    title: "Sayfa sayısı yok",
                    subtitle: "\(missingItems.count) kitap",
                    books: missingItems
                ))
            }

            return groups

        case .finished:
            var byMonth = [Int: [Book]]()
            for book in yearBooks {
                if let date = book.finishedDate {
                    let month = calendar.component(.month, from: date)
                    byMonth[month, default: []].append(book)
                }
            }
            let monthNames = calendar.standaloneMonthSymbols
            let shortMonths = calendar.shortMonthSymbols

            return (1...12).reversed().compactMap { month -> BreakdownGroup? in
                guard let list = byMonth[month], !list.isEmpty else { return nil }
                let sorted = list.sorted { ($0.finishedDate ?? .distantPast) > ($1.finishedDate ?? .distantPast) }
                let items = sorted.map { book -> BreakdownBook in
                    let dayText: String
                    if let date = book.finishedDate {
                        let day = calendar.component(.day, from: date)
                        dayText = "\(day) \(shortMonths[month - 1].capitalized)"
                    } else {
                        dayText = ""
                    }
                    return BreakdownBook(
                        book: book,
                        value: book.pageCount,
                        valueText: dayText,
                        subtitle: nil,
                        ratio: nil,
                        percentageText: nil
                    )
                }
                return BreakdownGroup(
                    id: "month_\(month)",
                    title: "\(monthNames[month - 1].capitalized) · \(items.count) kitap",
                    subtitle: nil,
                    books: items
                )
            }

        case .ratings:
            var byStars = [Int: [Book]]()
            for book in yearBooks {
                if let rating = book.rating, (1...5).contains(rating) {
                    byStars[rating, default: []].append(book)
                }
            }
            return (1...5).reversed().compactMap { stars -> BreakdownGroup? in
                guard let list = byStars[stars], !list.isEmpty else { return nil }
                let sorted = list.sorted { ($0.finishedDate ?? .distantPast) > ($1.finishedDate ?? .distantPast) }
                let items = sorted.map { book in
                    BreakdownBook(
                        book: book,
                        value: stars,
                        valueText: "\(stars) ★",
                        subtitle: nil,
                        ratio: nil,
                        percentageText: nil
                    )
                }
                return BreakdownGroup(
                    id: "\(stars)",
                    title: "\(stars) ★ · \(items.count) kitap",
                    subtitle: nil,
                    books: items
                )
            }

        case .genres:
            var categoryMap = [String: [Book]]()
            var categoryBookIDs = [String: Set<UUID>]()
            for book in yearBooks {
                let categories = !book.safeCategories.isEmpty ? book.safeCategories : (book.genre.map { [$0] } ?? [])
                for category in categories {
                    let trimmed = category.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmed.isEmpty else { continue }
                    if categoryBookIDs[trimmed, default: []].insert(book.id).inserted {
                        categoryMap[trimmed, default: []].append(book)
                    }
                }
            }
            return categoryMap.sorted {
                if $0.value.count != $1.value.count { return $0.value.count > $1.value.count }
                return $0.key.localizedCompare($1.key) == .orderedAscending
            }.map { entry in
                let items = entry.value.map { book in
                    let pages = book.pageCount ?? 0
                    return BreakdownBook(
                        book: book,
                        value: pages > 0 ? pages : nil,
                        valueText: pages > 0 ? "\(pages.formatted(.number)) sayfa" : "",
                        subtitle: nil,
                        ratio: nil,
                        percentageText: nil
                    )
                }
                return BreakdownGroup(
                    id: entry.key,
                    title: "\(entry.key) · \(items.count) kitap",
                    subtitle: nil,
                    books: items
                )
            }

        case .authors:
            var authorMap = [String: [Book]]()
            var authorBookIDs = [String: Set<UUID>]()
            for book in yearBooks {
                for author in book.authors {
                    let trimmed = author.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmed.isEmpty else { continue }
                    if authorBookIDs[trimmed, default: []].insert(book.id).inserted {
                        authorMap[trimmed, default: []].append(book)
                    }
                }
            }
            return authorMap.sorted {
                if $0.value.count != $1.value.count { return $0.value.count > $1.value.count }
                return $0.key.localizedCompare($1.key) == .orderedAscending
            }.map { entry in
                let items = entry.value.map { book in
                    let pages = book.pageCount ?? 0
                    return BreakdownBook(
                        book: book,
                        value: pages > 0 ? pages : nil,
                        valueText: pages > 0 ? "\(pages.formatted(.number)) sayfa" : "",
                        subtitle: nil,
                        ratio: nil,
                        percentageText: nil
                    )
                }
                return BreakdownGroup(
                    id: entry.key,
                    title: "\(entry.key) · \(items.count) kitap",
                    subtitle: nil,
                    books: items
                )
            }
        }
    }

    /// Builds monthly and cumulative book/page series for `year` and `year - 1`.
    func cumulativeSeries(
        for year: Int,
        books: [Book],
        dailyLogs: [DailyReadingLog] = [],
        sessions: [ReadingSession] = [],
        now: Date = Date()
    ) -> CumulativeYearComparison {
        let calendar = Calendar.current
        let currentYear = calendar.component(.year, from: now)
        let currentMonth = calendar.component(.month, from: now)
        let monthSymbols = calendar.shortMonthSymbols
        let loggedPagesByDay = DailyGoalCalculator.pagesByDay(
            dailyLogs: dailyLogs,
            sessions: sessions,
            calendar: calendar
        )

        func monthlyTotals(for targetYear: Int) -> (books: [Int: Int], pages: [Int: Int], source: PageSeriesSource) {
            var bookMap = [Int: Int]()
            var finishPageMap = [Int: Int]()
            for book in books where book.status == .read {
                guard let finished = book.finishedDate,
                      calendar.component(.year, from: finished) == targetYear else { continue }
                let m = calendar.component(.month, from: finished)
                bookMap[m, default: 0] += 1
                finishPageMap[m, default: 0] += (book.pageCount ?? 0)
            }

            var logPageMap = [Int: Int]()
            for (day, pages) in loggedPagesByDay where pages > 0 {
                if calendar.component(.year, from: day) == targetYear {
                    let m = calendar.component(.month, from: day)
                    logPageMap[m, default: 0] += pages
                }
            }

            if !logPageMap.isEmpty {
                return (bookMap, logPageMap, .readingLogs)
            }
            return (bookMap, finishPageMap, .finishMonth)
        }

        let selectedTotals = monthlyTotals(for: year)
        let maxSelectedMonth = (year == currentYear) ? currentMonth : 12
        var runBooks = 0
        var runPages = 0
        let currentPoints: [CumulativeMonthPoint] = (1...maxSelectedMonth).map { month in
            let mb = selectedTotals.books[month] ?? 0
            let mp = selectedTotals.pages[month] ?? 0
            runBooks += mb
            runPages += mp
            return CumulativeMonthPoint(
                month: month,
                monthName: monthSymbols[month - 1].capitalized,
                monthlyBooks: mb,
                cumulativeBooks: runBooks,
                monthlyPages: mp,
                cumulativePages: runPages
            )
        }

        let prevYear = year - 1
        let prevTotals = monthlyTotals(for: prevYear)
        let hasPrev = !prevTotals.books.isEmpty || prevTotals.pages.values.contains { $0 > 0 }
        let prevPoints: [CumulativeMonthPoint]
        if hasPrev {
            var pBooks = 0
            var pPages = 0
            prevPoints = (1...12).map { month in
                let mb = prevTotals.books[month] ?? 0
                let mp = prevTotals.pages[month] ?? 0
                pBooks += mb
                pPages += mp
                return CumulativeMonthPoint(
                    month: month,
                    monthName: monthSymbols[month - 1].capitalized,
                    monthlyBooks: mb,
                    cumulativeBooks: pBooks,
                    monthlyPages: mp,
                    cumulativePages: pPages
                )
            }
        } else {
            prevPoints = []
        }

        return CumulativeYearComparison(
            selectedYear: year,
            previousYear: prevYear,
            currentSeries: currentPoints,
            previousSeries: prevPoints,
            pageSource: selectedTotals.source,
            previousPageSource: hasPrev ? prevTotals.source : nil
        )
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

    @MainActor
    func syncBadgeUnlocks(books: [Book], context: ModelContext, now: Date = Date()) {
        badges = Badge.syncUnlocks(badges: badges, books: books, context: context, now: now)
    }

    /// Goal status line: neutral/encouraging pace message without blaming new readers.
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
