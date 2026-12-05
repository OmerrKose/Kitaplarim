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
        self.rating = book.rating.flatMap { (1...5).contains($0) ? $0 : nil }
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

extension Book {
    /// Creates a book from a server change; nil when the id is not a UUID. An unknown status falls back to `.wantToRead`.
    nonisolated convenience init?(syncDto dto: UserBookSyncDto) {
        guard let uuid = UUID(uuidString: dto.id) else { return nil }
        self.init(id: uuid, title: dto.title, authors: dto.authors, status: ReadingStatus(rawValue: dto.status) ?? .wantToRead)
        apply(dto)
    }

    /// Copies synced fields from `dto`; keeps the local ISBN, page count, status and cover URL when the server value is missing or invalid.
    nonisolated func apply(_ dto: UserBookSyncDto) {
        title = dto.title
        authors = dto.authors
        isbn = dto.isbn13 ?? isbn
        currentPage = dto.currentPage
        if let pageCount = dto.pageCount { self.pageCount = pageCount }
        if let status = ReadingStatus(rawValue: dto.status) { self.status = status }
        rating = dto.rating
        personalNotes = dto.personalNotes
        if let thumb = dto.thumbnailURL, let url = URL(string: thumb) {
            thumbnailURL = url
        }
        lastReadDate = dto.lastReadDate
        updatedAt = dto.updatedAt
        loanedTo = dto.loanedTo
        loanedAt = dto.loanedAt
        loanDueDate = dto.loanDueDate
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
