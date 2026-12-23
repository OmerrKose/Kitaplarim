//
//  DailyReadingLog.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.10.2026.
//

import Foundation
import SwiftData

@Model
final class DailyReadingLog {
    #Unique<DailyReadingLog>([\.day, \.sourceDeviceId])

    var day: Date
    var sourceDeviceId: String = ""
    var pagesRead: Int
    var minutesRead: Int
    var updatedAt: Date = Date()

    /// Marks the daily log as modified now for incremental sync.
    func touch(_ date: Date = Date()) {
        self.updatedAt = date
    }

    init(
        day: Date = Date(),
        sourceDeviceId: String = "",
        pagesRead: Int = 0,
        minutesRead: Int = 0,
        updatedAt: Date = Date()
    ) {
        self.day = day
        self.sourceDeviceId = sourceDeviceId
        self.pagesRead = pagesRead
        self.minutesRead = minutesRead
        self.updatedAt = updatedAt
    }
}

// MARK: - Pace Window Query

extension DailyReadingLog {
    /// Fetches only the logs inside `ReadingPaceEstimator`'s activity window; older logs never affect an estimate.
    static var paceWindowDescriptor: FetchDescriptor<DailyReadingLog> {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let cutoff = calendar.date(byAdding: .day, value: -(ReadingPaceEstimator.activityWindowDays - 1), to: today) ?? .distantPast
        return FetchDescriptor(predicate: #Predicate<DailyReadingLog> { $0.day >= cutoff })
    }
}
