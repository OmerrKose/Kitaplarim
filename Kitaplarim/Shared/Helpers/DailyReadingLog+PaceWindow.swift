//
//  DailyReadingLog+PaceWindow.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 22.11.2026.
//

import Foundation
import SwiftData

extension DailyReadingLog {
    /// Fetches only the logs inside `ReadingPaceEstimator`'s activity window; older logs never affect an estimate.
    static var paceWindowDescriptor: FetchDescriptor<DailyReadingLog> {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let cutoff = calendar.date(byAdding: .day, value: -(ReadingPaceEstimator.activityWindowDays - 1), to: today) ?? .distantPast
        return FetchDescriptor(predicate: #Predicate<DailyReadingLog> { $0.day >= cutoff })
    }
}
