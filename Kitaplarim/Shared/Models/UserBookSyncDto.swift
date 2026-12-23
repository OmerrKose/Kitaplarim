//
//  UserBookSyncDto.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 26.09.2026.
//

import Foundation

nonisolated public struct BookQuoteSyncDto: Codable, Sendable, Equatable {
    public let id: String
    public let text: String
    public let pageNumber: Int?
    public let note: String?
    public let dateAdded: Date

    public init(id: String, text: String, pageNumber: Int? = nil, note: String? = nil, dateAdded: Date = Date()) {
        self.id = id
        self.text = text
        self.pageNumber = pageNumber
        self.note = note
        self.dateAdded = dateAdded
    }

    init(from quote: BookQuote) {
        self.id = quote.id.uuidString
        self.text = quote.text
        self.pageNumber = quote.pageNumber
        self.note = quote.note
        self.dateAdded = quote.dateAdded
    }

    func toBookQuote() -> BookQuote {
        BookQuote(
            id: UUID(uuidString: id) ?? UUID(),
            text: text,
            pageNumber: pageNumber,
            dateAdded: dateAdded,
            note: note
        )
    }
}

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

    public let hasExtendedFields: Bool
    public let publisher: String?
    public let publishedDate: String?
    public let description: String?
    public let genre: String?
    public let categories: [String]?
    public let tags: [String]?
    public let translators: [String]?
    public let series: String?
    public let seriesNumber: String?
    public let languages: [String]?
    public let publicationPlace: String?
    public let originalPublishedDate: String?
    public let purchaseDate: Date?
    public let purchasePrice: Double?
    public let purchaseCurrency: String?
    public let addedDate: Date?
    public let startedDate: Date?
    public let finishedDate: Date?
    public let quotes: [BookQuoteSyncDto]?
    public let manualSortOrder: Int?
    public let coverUpdatedAt: Date?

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
        hasExtendedFields: Bool = true,
        publisher: String? = nil,
        publishedDate: String? = nil,
        description: String? = nil,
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
        addedDate: Date? = nil,
        startedDate: Date? = nil,
        finishedDate: Date? = nil,
        quotes: [BookQuoteSyncDto]? = nil,
        manualSortOrder: Int? = nil,
        coverUpdatedAt: Date? = nil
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
        self.hasExtendedFields = hasExtendedFields
        self.publisher = publisher
        self.publishedDate = publishedDate
        self.description = description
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
        self.addedDate = addedDate
        self.startedDate = startedDate
        self.finishedDate = finishedDate
        self.quotes = quotes
        self.manualSortOrder = manualSortOrder
        self.coverUpdatedAt = coverUpdatedAt
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        title = try c.decode(String.self, forKey: .title)
        authors = try c.decodeIfPresent([String].self, forKey: .authors) ?? []
        isbn13 = try c.decodeIfPresent(String.self, forKey: .isbn13)
        currentPage = try c.decodeIfPresent(Int.self, forKey: .currentPage) ?? 0
        pageCount = try c.decodeIfPresent(Int.self, forKey: .pageCount)
        status = try c.decodeIfPresent(String.self, forKey: .status) ?? "Want to Read"
        rating = try c.decodeIfPresent(Int.self, forKey: .rating)
        personalNotes = try c.decodeIfPresent(String.self, forKey: .personalNotes)
        thumbnailURL = try c.decodeIfPresent(String.self, forKey: .thumbnailURL)
        lastReadDate = try c.decodeIfPresent(Date.self, forKey: .lastReadDate)
        updatedAt = try c.decode(Date.self, forKey: .updatedAt)
        isDeleted = try c.decodeIfPresent(Bool.self, forKey: .isDeleted) ?? false
        loanedTo = try c.decodeIfPresent(String.self, forKey: .loanedTo)
        loanedAt = try c.decodeIfPresent(Date.self, forKey: .loanedAt)
        loanDueDate = try c.decodeIfPresent(Date.self, forKey: .loanDueDate)
        hasExtendedFields = try c.decodeIfPresent(Bool.self, forKey: .hasExtendedFields) ?? false
        publisher = try c.decodeIfPresent(String.self, forKey: .publisher)
        publishedDate = try c.decodeIfPresent(String.self, forKey: .publishedDate)
        description = try c.decodeIfPresent(String.self, forKey: .description)
        genre = try c.decodeIfPresent(String.self, forKey: .genre)
        categories = try c.decodeIfPresent([String].self, forKey: .categories)
        tags = try c.decodeIfPresent([String].self, forKey: .tags)
        translators = try c.decodeIfPresent([String].self, forKey: .translators)
        series = try c.decodeIfPresent(String.self, forKey: .series)
        seriesNumber = try c.decodeIfPresent(String.self, forKey: .seriesNumber)
        languages = try c.decodeIfPresent([String].self, forKey: .languages)
        publicationPlace = try c.decodeIfPresent(String.self, forKey: .publicationPlace)
        originalPublishedDate = try c.decodeIfPresent(String.self, forKey: .originalPublishedDate)
        purchaseDate = try c.decodeIfPresent(Date.self, forKey: .purchaseDate)
        purchasePrice = try c.decodeIfPresent(Double.self, forKey: .purchasePrice)
        purchaseCurrency = try c.decodeIfPresent(String.self, forKey: .purchaseCurrency)
        addedDate = try c.decodeIfPresent(Date.self, forKey: .addedDate)
        startedDate = try c.decodeIfPresent(Date.self, forKey: .startedDate)
        finishedDate = try c.decodeIfPresent(Date.self, forKey: .finishedDate)
        quotes = try c.decodeIfPresent([BookQuoteSyncDto].self, forKey: .quotes)
        manualSortOrder = try c.decodeIfPresent(Int.self, forKey: .manualSortOrder)
        coverUpdatedAt = try c.decodeIfPresent(Date.self, forKey: .coverUpdatedAt)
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
        self.hasExtendedFields = true
        self.publisher = book.publisher
        self.publishedDate = book.publishedDate
        self.description = book.descriptionText
        self.genre = book.genre
        self.categories = book.safeCategories
        self.tags = book.safeTags
        self.translators = book.safeTranslators
        self.series = book.series
        self.seriesNumber = book.seriesNumber
        self.languages = book.safeLanguages
        self.publicationPlace = book.publicationPlace
        self.originalPublishedDate = book.originalPublishedDate
        self.purchaseDate = book.purchaseDate
        self.purchasePrice = book.purchasePrice
        self.purchaseCurrency = book.purchaseCurrency
        self.addedDate = book.addedDate
        self.startedDate = book.startedDate
        self.finishedDate = book.finishedDate
        self.quotes = book.quotes?.map { BookQuoteSyncDto(from: $0) }
        self.manualSortOrder = book.manualSortOrder
        self.coverUpdatedAt = book.coverUpdatedAt
    }

    nonisolated public static func tombstone(id: UUID, updatedAt: Date = Date()) -> UserBookSyncDto {
        UserBookSyncDto(
            id: id.uuidString,
            title: "",
            authors: [],
            updatedAt: updatedAt,
            isDeleted: true,
            hasExtendedFields: false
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

    /// Copies synced fields from `dto`; clears extended fields when `dto.hasExtendedFields` is true.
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

        if dto.hasExtendedFields {
            publisher = dto.publisher
            publishedDate = dto.publishedDate
            descriptionText = dto.description
            genre = dto.genre
            categories = (dto.categories?.isEmpty == false) ? dto.categories : nil
            tags = (dto.tags?.isEmpty == false) ? dto.tags : nil
            translators = (dto.translators?.isEmpty == false) ? dto.translators : nil
            series = dto.series
            seriesNumber = dto.seriesNumber
            languages = (dto.languages?.isEmpty == false) ? dto.languages : nil
            publicationPlace = dto.publicationPlace
            originalPublishedDate = dto.originalPublishedDate
            purchaseDate = dto.purchaseDate
            purchasePrice = dto.purchasePrice
            purchaseCurrency = dto.purchaseCurrency
            if let addedDate = dto.addedDate { self.addedDate = addedDate }
            startedDate = dto.startedDate
            finishedDate = dto.finishedDate
            quotes = dto.quotes?.map { $0.toBookQuote() }
            manualSortOrder = dto.manualSortOrder
            coverUpdatedAt = dto.coverUpdatedAt
        }
    }
}

// MARK: - Expanded Sync Entity DTOs

nonisolated public struct ListSyncDto: Codable, Sendable, Equatable {
    public let id: String
    public let name: String
    public let createdDate: Date
    public let sortOrder: Int
    public let symbolName: String?
    public let hexColor: String?
    public let bookIds: [String]
    public let coverUpdatedAt: Date?
    public let updatedAt: Date
    public let isDeleted: Bool

    public init(
        id: String,
        name: String,
        createdDate: Date = Date(),
        sortOrder: Int = 0,
        symbolName: String? = nil,
        hexColor: String? = nil,
        bookIds: [String] = [],
        coverUpdatedAt: Date? = nil,
        updatedAt: Date = Date(),
        isDeleted: Bool = false
    ) {
        self.id = id
        self.name = name
        self.createdDate = createdDate
        self.sortOrder = sortOrder
        self.symbolName = symbolName
        self.hexColor = hexColor
        self.bookIds = bookIds
        self.coverUpdatedAt = coverUpdatedAt
        self.updatedAt = updatedAt
        self.isDeleted = isDeleted
    }

    nonisolated init(from list: LibraryList, isDeleted: Bool = false) {
        self.id = list.id.uuidString
        self.name = list.name
        self.createdDate = list.createdDate
        self.sortOrder = list.sortOrder
        self.symbolName = list.symbolName
        self.hexColor = list.hexColor
        self.bookIds = list.orderedBooks.map { $0.id.uuidString }
        self.coverUpdatedAt = list.coverUpdatedAt
        self.updatedAt = list.updatedAt
        self.isDeleted = isDeleted
    }

    nonisolated public static func tombstone(id: UUID, updatedAt: Date = Date()) -> ListSyncDto {
        ListSyncDto(id: id.uuidString, name: "", updatedAt: updatedAt, isDeleted: true)
    }
}

nonisolated public struct SessionSyncDto: Codable, Sendable, Equatable {
    public let id: String
    public let bookId: String?
    public let date: Date
    public let durationSeconds: Int
    public let startPage: Int
    public let endPage: Int
    public let notes: String?
    public let updatedAt: Date
    public let isDeleted: Bool

    public init(
        id: String,
        bookId: String? = nil,
        date: Date = Date(),
        durationSeconds: Int = 0,
        startPage: Int = 0,
        endPage: Int = 0,
        notes: String? = nil,
        updatedAt: Date = Date(),
        isDeleted: Bool = false
    ) {
        self.id = id
        self.bookId = bookId
        self.date = date
        self.durationSeconds = durationSeconds
        self.startPage = startPage
        self.endPage = endPage
        self.notes = notes
        self.updatedAt = updatedAt
        self.isDeleted = isDeleted
    }

    nonisolated init(from session: ReadingSession, isDeleted: Bool = false) {
        self.id = session.id.uuidString
        self.bookId = session.book?.id.uuidString
        self.date = session.date
        self.durationSeconds = max(0, Int(session.durationSeconds.rounded()))
        self.startPage = max(0, session.startPage)
        self.endPage = max(0, session.endPage)
        self.notes = session.notes
        self.updatedAt = session.updatedAt
        self.isDeleted = isDeleted
    }

    nonisolated public static func tombstone(id: UUID, updatedAt: Date = Date()) -> SessionSyncDto {
        SessionSyncDto(id: id.uuidString, updatedAt: updatedAt, isDeleted: true)
    }
}

nonisolated public struct DailyLogSyncDto: Codable, Sendable, Equatable {
    public let day: String
    public let sourceDeviceId: String
    public let pagesRead: Int
    public let minutesRead: Int
    public let updatedAt: Date

    private static let dayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    public init(day: String, sourceDeviceId: String, pagesRead: Int, minutesRead: Int, updatedAt: Date = Date()) {
        self.day = day
        self.sourceDeviceId = sourceDeviceId
        self.pagesRead = pagesRead
        self.minutesRead = minutesRead
        self.updatedAt = updatedAt
    }

    nonisolated init(from log: DailyReadingLog, fallbackDeviceId: String) {
        self.day = Self.dayFormatter.string(from: log.day)
        self.sourceDeviceId = log.sourceDeviceId.isEmpty ? fallbackDeviceId : log.sourceDeviceId
        self.pagesRead = max(0, log.pagesRead)
        self.minutesRead = max(0, log.minutesRead)
        self.updatedAt = log.updatedAt
    }

    public func parsedDay() -> Date? {
        Self.dayFormatter.date(from: day)
    }
}

nonisolated public struct BadgeUnlockSyncDto: Codable, Sendable, Equatable {
    public let badgeId: String
    public let unlockedAt: Date
    public let updatedAt: Date

    public init(badgeId: String, unlockedAt: Date, updatedAt: Date = Date()) {
        self.badgeId = badgeId
        self.unlockedAt = unlockedAt
        self.updatedAt = updatedAt
    }

    nonisolated init(from unlock: BadgeUnlock) {
        self.badgeId = unlock.badgeId
        self.unlockedAt = unlock.unlockedAt
        self.updatedAt = unlock.updatedAt
    }
}

nonisolated public enum AnyCodableValue: Codable, Sendable, Equatable {
    case string(String)
    case int(Int)
    case double(Double)
    case bool(Bool)
    case null

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
        } else if let b = try? container.decode(Bool.self) {
            self = .bool(b)
        } else if let i = try? container.decode(Int.self) {
            self = .int(i)
        } else if let d = try? container.decode(Double.self) {
            self = .double(d)
        } else if let s = try? container.decode(String.self) {
            self = .string(s)
        } else {
            self = .null
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .string(let s): try container.encode(s)
        case .int(let i):    try container.encode(i)
        case .double(let d): try container.encode(d)
        case .bool(let b):   try container.encode(b)
        case .null:          try container.encodeNil()
        }
    }

    public static func fromUserDefaults(_ raw: Any) -> AnyCodableValue? {
        if let num = raw as? NSNumber {
            if CFGetTypeID(num) == CFBooleanGetTypeID() {
                return .bool(num.boolValue)
            }
            let d = num.doubleValue
            if d.rounded() == d && d >= Double(Int.min) && d <= Double(Int.max) {
                return .int(num.intValue)
            }
            return .double(d)
        }
        if let str = raw as? String {
            return .string(str)
        }
        return nil
    }

    public func writeToUserDefaults(forKey key: String, userDefaults: UserDefaults) {
        switch self {
        case .string(let s): userDefaults.set(s, forKey: key)
        case .int(let i):    userDefaults.set(i, forKey: key)
        case .double(let d): userDefaults.set(d, forKey: key)
        case .bool(let b):   userDefaults.set(b, forKey: key)
        case .null:          userDefaults.removeObject(forKey: key)
        }
    }
}

nonisolated public struct SettingSyncDto: Codable, Sendable, Equatable {
    public let key: String
    public let value: AnyCodableValue
    public let updatedAt: Date

    public init(key: String, value: AnyCodableValue, updatedAt: Date = Date()) {
        self.key = key
        self.value = value
        self.updatedAt = updatedAt
    }
}

nonisolated public struct SyncRequestPayload: Codable, Sendable {
    public let deviceId: String
    public let since: Date?
    public let changes: [UserBookSyncDto]
    public let lists: [ListSyncDto]
    public let sessions: [SessionSyncDto]
    public let dailyLogs: [DailyLogSyncDto]
    public let badgeUnlocks: [BadgeUnlockSyncDto]
    public let settings: [SettingSyncDto]

    public init(
        deviceId: String,
        since: Date? = nil,
        changes: [UserBookSyncDto],
        lists: [ListSyncDto] = [],
        sessions: [SessionSyncDto] = [],
        dailyLogs: [DailyLogSyncDto] = [],
        badgeUnlocks: [BadgeUnlockSyncDto] = [],
        settings: [SettingSyncDto] = []
    ) {
        self.deviceId = deviceId
        self.since = since
        self.changes = changes
        self.lists = lists
        self.sessions = sessions
        self.dailyLogs = dailyLogs
        self.badgeUnlocks = badgeUnlocks
        self.settings = settings
    }
}

nonisolated public struct SyncResponsePayload: Codable, Sendable {
    public let serverTime: Date
    public let processedCount: Int
    public let serverChanges: [UserBookSyncDto]
    public let serverLists: [ListSyncDto]
    public let serverSessions: [SessionSyncDto]
    public let serverDailyLogs: [DailyLogSyncDto]
    public let serverBadgeUnlocks: [BadgeUnlockSyncDto]
    public let serverSettings: [SettingSyncDto]

    public init(
        serverTime: Date,
        processedCount: Int,
        serverChanges: [UserBookSyncDto],
        serverLists: [ListSyncDto] = [],
        serverSessions: [SessionSyncDto] = [],
        serverDailyLogs: [DailyLogSyncDto] = [],
        serverBadgeUnlocks: [BadgeUnlockSyncDto] = [],
        serverSettings: [SettingSyncDto] = []
    ) {
        self.serverTime = serverTime
        self.processedCount = processedCount
        self.serverChanges = serverChanges
        self.serverLists = serverLists
        self.serverSessions = serverSessions
        self.serverDailyLogs = serverDailyLogs
        self.serverBadgeUnlocks = serverBadgeUnlocks
        self.serverSettings = serverSettings
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        serverTime = try c.decode(Date.self, forKey: .serverTime)
        processedCount = try c.decode(Int.self, forKey: .processedCount)
        serverChanges = try c.decodeIfPresent([UserBookSyncDto].self, forKey: .serverChanges) ?? []
        serverLists = try c.decodeIfPresent([ListSyncDto].self, forKey: .serverLists) ?? []
        serverSessions = try c.decodeIfPresent([SessionSyncDto].self, forKey: .serverSessions) ?? []
        serverDailyLogs = try c.decodeIfPresent([DailyLogSyncDto].self, forKey: .serverDailyLogs) ?? []
        serverBadgeUnlocks = try c.decodeIfPresent([BadgeUnlockSyncDto].self, forKey: .serverBadgeUnlocks) ?? []
        serverSettings = try c.decodeIfPresent([SettingSyncDto].self, forKey: .serverSettings) ?? []
    }
}
