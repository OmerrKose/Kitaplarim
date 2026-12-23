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
        let currentDeviceId = LibrarySyncService.shared.deviceId

        let descriptor = FetchDescriptor<DailyReadingLog>(
            predicate: #Predicate<DailyReadingLog> { log in
                log.day == today
            }
        )

        let existingForToday = (try? modelContext.fetch(descriptor)) ?? []
        let ownLogs = existingForToday.filter { $0.sourceDeviceId == currentDeviceId || $0.sourceDeviceId.isEmpty }
        if let primaryLog = ownLogs.first {
            if primaryLog.sourceDeviceId.isEmpty {
                primaryLog.sourceDeviceId = currentDeviceId
            }
            primaryLog.pagesRead += delta
            primaryLog.minutesRead += mins
            primaryLog.touch()
            if ownLogs.count > 1 {
                for duplicate in ownLogs.dropFirst() {
                    primaryLog.pagesRead += duplicate.pagesRead
                    primaryLog.minutesRead += duplicate.minutesRead
                    modelContext.delete(duplicate)
                }
            }
        } else {
            let newLog = DailyReadingLog(
                day: today,
                sourceDeviceId: currentDeviceId,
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
