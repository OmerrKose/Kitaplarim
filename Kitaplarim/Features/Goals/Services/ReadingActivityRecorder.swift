//
//  ReadingActivityRecorder.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.10.2026.
//

import Foundation
import SwiftData

@MainActor
public enum ReadingActivityRecorder {
    /// Records reading progress increase (pages and/or minutes) for today into `DailyReadingLog`.
    /// Also notifies `NotificationScheduler` to dismiss today's pending daily reminder.
    public static func record(
        pagesDelta: Int,
        minutes: Int = 0,
        context: ModelContext? = nil
    ) {
        let delta = max(0, pagesDelta)
        let mins = max(0, minutes)
        guard delta > 0 || mins > 0 else { return }

        let modelContext = context ?? AppModelContainer.shared.mainContext
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())

        let descriptor = FetchDescriptor<DailyReadingLog>(
            predicate: #Predicate<DailyReadingLog> { log in
                log.day == today
            }
        )

        let existingLogs = (try? modelContext.fetch(descriptor)) ?? []
        if let primaryLog = existingLogs.first {
            primaryLog.pagesRead += delta
            primaryLog.minutesRead += mins
            if existingLogs.count > 1 {
                for duplicate in existingLogs.dropFirst() {
                    primaryLog.pagesRead += duplicate.pagesRead
                    primaryLog.minutesRead += duplicate.minutesRead
                    modelContext.delete(duplicate)
                }
            }
        } else {
            let newLog = DailyReadingLog(
                day: today,
                pagesRead: delta,
                minutesRead: mins
            )
            modelContext.insert(newLog)
        }

        try? modelContext.save()
        UserDefaults.standard.set(NotificationPlanBuilder.dayKey(for: Date()), forKey: ReminderDefaultsKey.lastReadDay)

        Task { @MainActor in
            await NotificationScheduler.shared.handleReadingActivityRecordedToday()
        }
    }
}
