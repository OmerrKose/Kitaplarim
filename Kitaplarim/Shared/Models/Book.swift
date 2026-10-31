//
//  Book.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import Foundation
import SwiftData

@Model
final class Book {
    var id: UUID
    var title: String
    var authors: [String]
    var isbn: String?
    var pageCount: Int?
    var publisher: String?
    var publishedDate: String?
    var descriptionText: String?
    var thumbnailURL: URL?
    var coverImageData: Data?
    
    // Legacy genre field, keeping for migration/compatibility
    var genre: String?
    
    // New Categorization Fields
    var categories: [String]?
    var tags: [String]?
    
    // New Detailed Info
    var translators: [String]?
    var series: String?
    var seriesNumber: String? // String instead of Int to support e.g. "1.5"
    var languages: [String]?
    var publicationPlace: String?
    var originalPublishedDate: String?
    
    // Purchase Info
    var purchaseDate: Date?
    var purchasePrice: Double?
    var purchaseCurrency: String?
    var addedDate: Date
    var startedDate: Date?     // set when reading progress starts (page > 0)
    var finishedDate: Date?    // set automatically when status → .read
    var rating: Int?           // 1–5 stars
    var personalNotes: String?
    var quotes: [BookQuote]?
    var currentPage: Int?      // for reading progress
    var manualSortOrder: Int?  // user-defined drag-and-drop order (nil = use addedDate)
    var lastReadDate: Date?    // tracks most recent reading activity timestamp
    var updatedAt: Date = Date() // tracks latest modification timestamp for sync
    // Loan Tracking (Ödünç Takibi)
    var loanedTo: String?
    var loanedAt: Date?
    var loanDueDate: Date?
    // Status
    var status: ReadingStatus

    // Relationships
    var lists: [LibraryList]?
    @Relationship(deleteRule: .cascade, inverse: \ReadingSession.book)
    var sessions: [ReadingSession]?

    // Computed helpers for cleaner access
    var safeCategories: [String] { categories ?? [] }
    var safeTags: [String] { tags ?? [] }
    var safeTranslators: [String] { translators ?? [] }
    var safeLanguages: [String] { languages ?? [] }
    var safeAuthors: [String] { authors.isEmpty ? [] : authors } // authors is non-optional already
    var safeQuotes: [BookQuote] { quotes ?? [] }
    var safeSessions: [ReadingSession] { sessions ?? [] }

    /// Whether this book is currently loaned out to someone
    var isLoaned: Bool { loanedTo != nil }

    /// Whether this loan is past its due date
    var isLoanOverdue: Bool {
        guard isLoaned, let loanDueDate else { return false }
        return Calendar.current.startOfDay(for: loanDueDate) < Calendar.current.startOfDay(for: Date())
    }

    /// Compact duration text representing how long the book has been loaned out (e.g. "12 gündür")
    var daysLoanedText: String? {
        guard let loanedAt else { return nil }
        let calendar = Calendar.current
        let start1 = calendar.startOfDay(for: loanedAt)
        let start2 = calendar.startOfDay(for: Date())
        let days = max(0, calendar.dateComponents([.day], from: start1, to: start2).day ?? 0)
        return "\(days) gündür"
    }

    /// Formatted borrower name with Turkish locative apostrophe suffix (e.g. "Ali'de", "Ahmet'te")
    var loanBorrowerDisplayText: String? {
        guard let borrower = loanedTo?.trimmingCharacters(in: .whitespacesAndNewlines), !borrower.isEmpty else {
            return nil
        }
        let vowels: [Character: Bool] = [
            "e": true, "i": true, "ö": true, "ü": true, "E": true, "İ": true, "Ö": true, "Ü": true,
            "a": false, "ı": false, "o": false, "u": false, "A": false, "I": false, "O": false, "U": false
        ]
        let hardConsonants: Set<Character> = ["f", "s", "t", "k", "ç", "ş", "h", "p", "F", "S", "T", "K", "Ç", "Ş", "H", "P"]
        var isFront = true
        for ch in borrower.reversed() {
            if let front = vowels[ch] {
                isFront = front
                break
            }
        }
        let lastChar = borrower.last ?? " "
        let dOrT = hardConsonants.contains(lastChar) ? "t" : "d"
        let eOrA = isFront ? "e" : "a"
        return "\(borrower)'\(dOrT)\(eOrA)"
    }

    /// Marks the book as loaned to a specific borrower
    func lend(to borrower: String, date: Date = Date(), dueDate: Date? = nil) {
        let trimmed = borrower.trimmingCharacters(in: .whitespacesAndNewlines)
        self.loanedTo = trimmed.isEmpty ? nil : trimmed
        self.loanedAt = date
        self.loanDueDate = dueDate
        self.updatedAt = Date()
    }

    /// Clears the loan status when the book is returned
    func returnFromLoan() {
        self.loanedTo = nil
        self.loanedAt = nil
        self.loanDueDate = nil
        self.updatedAt = Date()
    }

    /// Average reading speed in minutes per page based on past sessions
    var averageMinutesPerPage: Double? {
        let valid = safeSessions.filter { $0.pagesRead > 0 && $0.durationSeconds >= 30 }
        guard !valid.isEmpty else { return nil }
        let totalMins = valid.reduce(0.0) { $0 + ($1.durationSeconds / 60.0) }
        let totalPages = valid.reduce(0) { $0 + $1.pagesRead }
        guard totalPages > 0 else { return nil }
        return totalMins / Double(totalPages)
    }

    /// Estimated remaining reading time formatted (e.g. "2 sa 15 dk")
    var estimatedRemainingReadingTimeText: String? {
        guard let total = pageCount, let current = currentPage, total > current,
              let pace = averageMinutesPerPage else { return nil }
        let remainingPages = total - current
        let totalMinutes = Int(Double(remainingPages) * pace)
        guard totalMinutes > 0 else { return nil }
        if totalMinutes >= 60 {
            let hours = totalMinutes / 60
            let mins = totalMinutes % 60
            return "\(hours) sa \(mins) dk"
        } else {
            return "\(totalMinutes) dk"
        }
    }

    /// Safely updates reading progress and automatically adjusts status and finishedDate
    func setProgress(to page: Int) {
        let maxPages = pageCount ?? Int.max
        let clamped = max(0, min(page, maxPages))
        let now = Date()
        self.currentPage = clamped
        self.lastReadDate = now
        self.updatedAt = now
        if self.startedDate == nil && clamped > 0 {
            self.startedDate = now
        }
        if let total = pageCount, clamped >= total {
            if self.status != .read {
                self.status = .read
                self.finishedDate = now
            }
        } else if clamped > 0 && self.status == .wantToRead {
            self.status = .reading
        }
    }
    /// Increments reading progress by a delta
    func incrementProgress(by delta: Int) {
        setProgress(to: (currentPage ?? 0) + delta)
    }

    init(
        id: UUID = UUID(),
        title: String,
        authors: [String],
        isbn: String? = nil,
        pageCount: Int? = nil,
        publisher: String? = nil,
        publishedDate: String? = nil,
        descriptionText: String? = nil,
        thumbnailURL: URL? = nil,
        genre: String? = nil,
        categories: [String]? = nil,
        tags: [String]? = nil,
        translators: [String]? = nil,
        series: String? = nil,
        seriesNumber: String? = nil,
        languages: [String]? = nil,
        publicationPlace: String? = nil,
        originalPublishedDate: String? = nil,
        purchaseDate: Date? = nil,
        purchasePrice: Double? = nil,
        purchaseCurrency: String? = nil,
        status: ReadingStatus = .wantToRead,
        addedDate: Date = Date(),
        startedDate: Date? = nil,
        finishedDate: Date? = nil,
        rating: Int? = nil,
        personalNotes: String? = nil,
        quotes: [BookQuote]? = nil,
        currentPage: Int? = nil,
        manualSortOrder: Int? = nil,
        lastReadDate: Date? = nil,
        updatedAt: Date = Date(),
        loanedTo: String? = nil,
        loanedAt: Date? = nil,
        loanDueDate: Date? = nil,
    ) {
        self.id = id
        self.title = title
        self.authors = authors
        self.isbn = isbn
        self.pageCount = pageCount
        self.publisher = publisher
        self.publishedDate = publishedDate
        self.descriptionText = descriptionText
        self.thumbnailURL = thumbnailURL
        self.genre = genre
        self.categories = categories
        self.tags = tags
        self.translators = translators
        self.series = series
        self.seriesNumber = seriesNumber
        self.languages = languages
        self.publicationPlace = publicationPlace
        self.originalPublishedDate = originalPublishedDate
        self.purchaseDate = purchaseDate
        self.purchasePrice = purchasePrice
        self.purchaseCurrency = purchaseCurrency
        self.status = status
        self.addedDate = addedDate
        self.finishedDate = finishedDate
        self.startedDate = startedDate
        self.rating = rating
        self.personalNotes = personalNotes
        self.quotes = quotes
        self.currentPage = currentPage
        self.manualSortOrder = manualSortOrder
        self.lastReadDate = lastReadDate
        self.updatedAt = updatedAt
        self.loanedTo = loanedTo
        self.loanedAt = loanedAt
        self.loanDueDate = loanDueDate
    }
}

enum ReadingStatus: String, Codable, CaseIterable, Identifiable {
    case wantToRead = "Want to Read"
    case reading = "Reading"
    case read = "Read"
    case didNotFinish = "Did Not Finish"

    var id: String { rawValue }
}
