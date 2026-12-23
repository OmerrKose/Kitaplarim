//
//  ReadingSession.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 06.09.2026.
//

import Foundation
import SwiftData

@Model
final class ReadingSession {
    var id: UUID
    var date: Date
    var durationSeconds: TimeInterval
    var startPage: Int
    var endPage: Int
    var notes: String?
    var updatedAt: Date = Date()
    
    // Relationship back to Book
    var book: Book?

    var pagesRead: Int {
        max(0, endPage - startPage)
    }

    /// Reading pace in minutes per page (e.g. 1.8 mins/page)
    var minutesPerPage: Double {
        guard pagesRead > 0 else { return 0 }
        return (durationSeconds / 60.0) / Double(pagesRead)
    }

    /// Formatted duration (e.g. "25 dk" or "1 sa 10 dk")
    var formattedDuration: String {
        let minutes = Int(durationSeconds) / 60
        if minutes >= 60 {
            let hours = minutes / 60
            let remMin = minutes % 60
            return "\(hours) sa \(remMin) dk"
        } else {
            return "\(max(1, minutes)) dk"
        }
    }

    /// Marks the session as modified now for incremental sync.
    func touch(_ date: Date = Date()) {
        self.updatedAt = date
    }

    init(
        id: UUID = UUID(),
        date: Date = Date(),
        durationSeconds: TimeInterval,
        startPage: Int,
        endPage: Int,
        notes: String? = nil,
        book: Book? = nil,
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.date = date
        self.durationSeconds = durationSeconds
        self.startPage = startPage
        self.endPage = endPage
        self.notes = notes
        self.book = book
        self.updatedAt = updatedAt
    }
}
