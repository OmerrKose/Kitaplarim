//
//  UserBookSyncDto.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 26.09.2026.
//

import Foundation

public struct UserBookSyncDto: Codable, Sendable {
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

    public init(from book: Book, isDeleted: Bool = false) {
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
        self.updatedAt = book.lastReadDate ?? book.addedDate
        self.isDeleted = isDeleted
    }
}

public struct SyncRequestPayload: Codable, Sendable {
    public let deviceId: String
    public let since: Date?
    public let changes: [UserBookSyncDto]

    public init(deviceId: String, since: Date? = nil, changes: [UserBookSyncDto]) {
        self.deviceId = deviceId
        self.since = since
        self.changes = changes
    }
}

public struct SyncResponsePayload: Codable, Sendable {
    public let serverTime: Date
    public let processedCount: Int
    public let serverChanges: [UserBookSyncDto]
}
