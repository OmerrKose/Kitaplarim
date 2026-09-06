//
//  WidgetModels.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.08.2026.
//

import Foundation

// MARK: - Currently Reading Model
public struct CurrentlyReadingWidgetData: Codable, Identifiable, Sendable {
    public let id: UUID
    public let title: String
    public let author: String
    public let currentPage: Int
    public let totalPages: Int
    public let coverImageData: Data?
    public let coverFilename: String?
    public let genre: String?

    public var coverFileURL: URL? {
        guard let coverFilename else { return nil }
        guard let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.com.omerkose.Kitaplarim") else { return nil }
        return container.appendingPathComponent("WidgetCovers", isDirectory: true).appendingPathComponent(coverFilename)
    }

    public var progress: Double {
        guard totalPages > 0 else { return 0.0 }
        return min(max(Double(currentPage) / Double(totalPages), 0.0), 1.0)
    }

    public var progressPercentage: Int {
        Int(progress * 100)
    }

    public init(
        id: UUID,
        title: String,
        author: String,
        currentPage: Int,
        totalPages: Int,
        coverImageData: Data? = nil,
        coverFilename: String? = nil,
        genre: String? = nil
    ) {
        self.id = id
        self.title = title
        self.author = author
        self.currentPage = currentPage
        self.totalPages = totalPages
        self.coverImageData = coverImageData
        self.coverFilename = coverFilename
        self.genre = genre
    }

    public static let placeholder = CurrentlyReadingWidgetData(
        id: UUID(),
        title: "Kürk Mantolu Madonna",
        author: "Sabahattin Ali",
        currentPage: 86,
        totalPages: 160,
        genre: "Klasik"
    )
}

// MARK: - Reading Goal Model
public struct ReadingGoalWidgetData: Codable, Sendable {
    public let targetYear: Int
    public let goalCount: Int
    public let readCount: Int
    public let totalPagesRead: Int
    public let streakDays: Int

    public var progress: Double {
        guard goalCount > 0 else { return 0.0 }
        return min(max(Double(readCount) / Double(goalCount), 0.0), 1.0)
    }

    public var progressPercentage: Int {
        Int(progress * 100)
    }

    public init(
        targetYear: Int,
        goalCount: Int,
        readCount: Int,
        totalPagesRead: Int,
        streakDays: Int = 0
    ) {
        self.targetYear = targetYear
        self.goalCount = goalCount
        self.readCount = readCount
        self.totalPagesRead = totalPagesRead
        self.streakDays = streakDays
    }

    public static let placeholder = ReadingGoalWidgetData(
        targetYear: Calendar.current.component(.year, from: Date()),
        goalCount: 24,
        readCount: 18,
        totalPagesRead: 5420,
        streakDays: 12
    )
}

// MARK: - Daily Quote Model
public struct DailyQuoteWidgetData: Codable, Identifiable, Sendable {
    public let id: UUID
    public let text: String
    public let bookTitle: String
    public let author: String
    public let pageNumber: Int?
    public let dateAdded: Date

    public init(
        id: UUID = UUID(),
        text: String,
        bookTitle: String,
        author: String,
        pageNumber: Int? = nil,
        dateAdded: Date = Date()
    ) {
        self.id = id
        self.text = text
        self.bookTitle = bookTitle
        self.author = author
        self.pageNumber = pageNumber
        self.dateAdded = dateAdded
    }

    public static let placeholder = DailyQuoteWidgetData(
        text: "İnsanları tanıdıkça yalnızlığı daha çok seviyorum.",
        bookTitle: "Kürk Mantolu Madonna",
        author: "Sabahattin Ali",
        pageNumber: 42
    )
}

// MARK: - Shared Payload Container
public struct WidgetSharedPayload: Codable, Sendable {
    public let currentlyReading: [CurrentlyReadingWidgetData]
    public let goal: ReadingGoalWidgetData
    public let quotes: [DailyQuoteWidgetData]
    public let lastUpdated: Date

    public init(
        currentlyReading: [CurrentlyReadingWidgetData],
        goal: ReadingGoalWidgetData,
        quotes: [DailyQuoteWidgetData],
        lastUpdated: Date = Date()
    ) {
        self.currentlyReading = currentlyReading
        self.goal = goal
        self.quotes = quotes
        self.lastUpdated = lastUpdated
    }

    public static let placeholder = WidgetSharedPayload(
        currentlyReading: [CurrentlyReadingWidgetData.placeholder],
        goal: ReadingGoalWidgetData.placeholder,
        quotes: [DailyQuoteWidgetData.placeholder]
    )
}
