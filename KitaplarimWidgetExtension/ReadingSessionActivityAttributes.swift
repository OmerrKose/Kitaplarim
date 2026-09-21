//
//  ReadingSessionActivityAttributes.swift
//  KitaplarimWidgetExtension
//
//  Created by Ömer Köse on 10.09.2026.
//

#if os(iOS)
import Foundation
import ActivityKit

@available(iOS 16.1, *)
public nonisolated struct ReadingSessionActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable, Sendable {
        public var isPaused: Bool
        public var currentElapsedSeconds: TimeInterval
        public var currentPage: Int

        public init(isPaused: Bool, currentElapsedSeconds: TimeInterval, currentPage: Int) {
            self.isPaused = isPaused
            self.currentElapsedSeconds = currentElapsedSeconds
            self.currentPage = currentPage
        }
    }

    public var bookTitle: String
    public var bookAuthor: String
    public var startPage: Int
    public var totalPages: Int
    public var sessionStartDate: Date

    public init(bookTitle: String, bookAuthor: String, startPage: Int, totalPages: Int, sessionStartDate: Date) {
        self.bookTitle = bookTitle
        self.bookAuthor = bookAuthor
        self.startPage = startPage
        self.totalPages = totalPages
        self.sessionStartDate = sessionStartDate
    }
}
#endif
