//
//  UserBookSyncDto.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 26.09.2026.
//

import Foundation

nonisolated public struct UserBookSyncDto: Codable, Sendable, Equatable {
    public let id: String
    public let title: String
    public let authors: [String]
    public let isbn13: String?
    public let currentPage: Int
    public let pageCount: Int?
    public let status: String
    public let rating: Int?
    public let personalNotes: String?
    public let thumbnailURL: String?
    public let lastReadDate: Date?
    public let updatedAt: Date
    public let isDeleted: Bool
    public let loanedTo: String?
    public let loanedAt: Date?
    public let loanDueDate: Date?
    public init(
        id: String,
        title: String,
        authors: [String],
        isbn13: String? = nil,
        currentPage: Int = 0,
        pageCount: Int? = nil,
        status: String = "wantToRead",
        rating: Int? = nil,
        personalNotes: String? = nil,
        thumbnailURL: String? = nil,
        lastReadDate: Date? = nil,
        updatedAt: Date = Date(),
        isDeleted: Bool = false,
        loanedTo: String? = nil,
        loanedAt: Date? = nil,
        loanDueDate: Date? = nil,
    ) {
        self.id = id
        self.title = title
        self.authors = authors
        self.isbn13 = isbn13
        self.currentPage = currentPage
        self.pageCount = pageCount
        self.status = status
        self.rating = rating
        self.personalNotes = personalNotes
        self.thumbnailURL = thumbnailURL
        self.lastReadDate = lastReadDate
        self.updatedAt = updatedAt
        self.isDeleted = isDeleted
        self.loanedTo = loanedTo
        self.loanedAt = loanedAt
        self.loanDueDate = loanDueDate
    }

    nonisolated init(from book: Book, isDeleted: Bool = false) {
        self.id = book.id.uuidString
        self.title = book.title
        self.authors = book.authors
        self.isbn13 = book.isbn
        self.currentPage = book.currentPage ?? 0
        self.pageCount = book.pageCount
        self.status = book.status.rawValue
        self.rating = book.rating
        self.personalNotes = book.personalNotes
        self.thumbnailURL = book.thumbnailURL?.absoluteString
        self.lastReadDate = book.lastReadDate
        self.updatedAt = book.updatedAt
        self.isDeleted = isDeleted
        self.loanedTo = book.loanedTo
        self.loanedAt = book.loanedAt
        self.loanDueDate = book.loanDueDate
    }

    nonisolated public static func tombstone(id: UUID, updatedAt: Date = Date()) -> UserBookSyncDto {
        UserBookSyncDto(
            id: id.uuidString,
            title: "",
            authors: [],
            updatedAt: updatedAt,
            isDeleted: true
        )
    }
}

nonisolated public struct SyncRequestPayload: Codable, Sendable {
    public let deviceId: String
    public let since: Date?
    public let changes: [UserBookSyncDto]

    public init(deviceId: String, since: Date? = nil, changes: [UserBookSyncDto]) {
        self.deviceId = deviceId
        self.since = since
        self.changes = changes
    }
}

nonisolated public struct SyncResponsePayload: Codable, Sendable {
    public let serverTime: Date
    public let processedCount: Int
    public let serverChanges: [UserBookSyncDto]
}
