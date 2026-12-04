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
    @Attribute(.unique)
    var day: Date

    var pagesRead: Int
    var minutesRead: Int

    init(
        day: Date = Date(),
        pagesRead: Int = 0,
        minutesRead: Int = 0
    ) {
        self.day = day
        self.pagesRead = pagesRead
        self.minutesRead = minutesRead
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
