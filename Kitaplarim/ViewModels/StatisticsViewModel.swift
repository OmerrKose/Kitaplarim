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

struct GenreDistribution: Identifiable, Equatable {
    var id: String { name }
    let name: String
    let count: Int
    let color: Color
}

struct RatingDistribution: Identifiable, Equatable {
    var id: Int { stars }
    let stars: Int
    let count: Int
}

@Observable
final class StatisticsViewModel {
    // Basic stats
    private(set) var totalBooks: Int = 0
    private(set) var readBooks: Int = 0
    private(set) var readingBooks: Int = 0
    private(set) var wantToReadBooks: Int = 0

    // Advanced analytics
    private(set) var totalPagesRead: Int = 0
    private(set) var currentYearFinishedBooks: Int = 0
    private(set) var monthlyCounts: [MonthlyReadingCount] = []
    private(set) var topGenres: [GenreDistribution] = []
    private(set) var ratingDistribution: [RatingDistribution] = []
    private(set) var badges: [Badge] = []

    // Selected year for analytics dashboard
    var selectedYear: Int = Calendar.current.component(.year, from: Date())

    func update(from books: [Book]) {
        // Basic counts
        totalBooks = books.count
        let readList = books.filter { $0.status == .read }
        readBooks = readList.count
        readingBooks = books.filter { $0.status == .reading }.count
        wantToReadBooks = totalBooks - readBooks - readingBooks

        // Total pages read calculation:
        // Pages from finished books + current page of currently reading books
        totalPagesRead = books.reduce(0) { sum, book in
            if book.status == .read {
                return sum + (book.pageCount ?? 0)
            } else if book.status == .reading {
                return sum + (book.currentPage ?? 0)
            }
            return sum
        }

        // Current Year Finished Books
        let calendar = Calendar.current
        let yearBooks = readList.filter { book in
            guard let finishedDate = book.finishedDate else { return false }
            return calendar.component(.year, from: finishedDate) == selectedYear
        }
        currentYearFinishedBooks = yearBooks.count

        // Monthly Breakdown for selected year
        let dateFormatter = DateFormatter()
        dateFormatter.locale = Locale.current
        let monthSymbols = dateFormatter.shortMonthSymbols ?? ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

        var monthlyMap = [Int: Int]()
        for month in 1...12 {
            monthlyMap[month] = 0
        }
        for book in yearBooks {
            if let finishedDate = book.finishedDate {
                let month = calendar.component(.month, from: finishedDate)
                monthlyMap[month, default: 0] += 1
            }
        }

        monthlyCounts = (1...12).map { month in
            let symbol = monthSymbols[month - 1].capitalized
            return MonthlyReadingCount(month: month, monthName: symbol, count: monthlyMap[month] ?? 0)
        }

        // Top Genres / Categories
        var categoryMap = [String: Int]()
        for book in readList {
            let categories = book.safeCategories.isEmpty ? (book.genre != nil ? [book.genre!] : []) : book.safeCategories
            for category in categories {
                let trimmed = category.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty {
                    categoryMap[trimmed, default: 0] += 1
                }
            }
        }

        let palette: [Color] = [.indigo, .purple, .teal, .blue, .orange, .pink, .green, .mint]
        var colorIndex = 0
        topGenres = categoryMap.sorted(by: { $0.value > $1.value })
            .prefix(5)
            .map { key, value in
                let color = palette[colorIndex % palette.count]
                colorIndex += 1
                return GenreDistribution(name: key, count: value, color: color)
            }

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
