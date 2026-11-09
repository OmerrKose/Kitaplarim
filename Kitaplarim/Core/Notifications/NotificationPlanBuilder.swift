//
//  NotificationPlanBuilder.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import Foundation

public enum NotificationPlanBuilder {
    public static let dailyReminderPrefix = "daily-reading-reminder-"
    public static let dailyReminderBaseIdentifier = "daily-reading-reminder"
    public static let loanReminderPrefix = "loan-"
    public static let legacyDailyReminderIdentifier = "com.kitaplarim.dailyReadingReminder"
    public static let legacyLoanReminderPrefix = "com.kitaplarim.loanReminder."

    public static func dayKey(for date: Date, calendar: Calendar = .current) -> String {
        let comps = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d%02d%02d", comps.year ?? 0, comps.month ?? 0, comps.day ?? 0)
    }

    public static func dailyReminderIdentifier(for date: Date, calendar: Calendar = .current) -> String {
        "\(dailyReminderPrefix)\(dayKey(for: date, calendar: calendar))"
    }

    public static func dailyReminderIdentifier(forDayKey dayKey: String) -> String {
        "\(dailyReminderPrefix)\(dayKey)"
    }

    public static func loanReminderIdentifier(for bookId: UUID) -> String {
        "\(loanReminderPrefix)\(bookId.uuidString)"
    }

    /// Pure scheduling-plan function for daily reading reminders.
    /// Given `now`, target `hour` / `minute`, and `lastReadDay`, computes the exact dated notifications
    /// for the next `daysAhead` days without duplicate repeating triggers.
    ///
    /// - Parameters:
    ///   - now: Reference date/time.
    ///   - hour: Target reminder hour (0-23).
    ///   - minute: Target reminder minute (0-59).
    ///   - weekdays: Active weekdays OptionSet.
    ///   - lastReadDay: Optional YYYYMMDD string. If matching today, today's reminder is skipped.
    ///   - daysAhead: Number of calendar days to schedule (default 7).
    ///   - calendar: Calendar instance.
    /// - Returns: List of scheduled notification items.
    public static func calculateDailyReminderPlan(
        now: Date,
        hour: Int,
        minute: Int,
        weekdays: ReminderWeekday = .all,
        lastReadDay: String? = nil,
        daysAhead: Int = 7,
        calendar: Calendar = .current
    ) -> [DailyReminderScheduleItem] {
        guard daysAhead > 0 else { return [] }
        let effectiveWeekdays = weekdays.isEmpty ? .all : weekdays
        var items: [DailyReminderScheduleItem] = []
        let todayKey = dayKey(for: now, calendar: calendar)

        for offset in 0..<daysAhead {
            guard let targetDay = calendar.date(byAdding: .day, value: offset, to: now),
                  let fireDate = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: targetDay) else {
                continue
            }

            guard effectiveWeekdays.contains(date: targetDay, calendar: calendar) else {
                continue
            }

            let targetKey = dayKey(for: targetDay, calendar: calendar)

            if offset == 0 {
                // Skip today if the user has already read today
                if let lastReadDay, lastReadDay == todayKey {
                    continue
                }
                // Skip today if the scheduled time has already passed
                if fireDate <= now {
                    continue
                }
            }

            let comps = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
            let identifier = "\(dailyReminderPrefix)\(targetKey)"
            items.append(DailyReminderScheduleItem(identifier: identifier, date: fireDate, dateComponents: comps))
        }

        return items
    }

    public static func calculateDailyReminderPlan(
        now: Date,
        hour: Int,
        minute: Int,
        weekdays: ReminderWeekday = .all,
        lastReadDate: Date?,
        daysAhead: Int = 7,
        calendar: Calendar = .current
    ) -> [DailyReminderScheduleItem] {
        let key = lastReadDate.map { dayKey(for: $0, calendar: calendar) }
        return calculateDailyReminderPlan(
            now: now,
            hour: hour,
            minute: minute,
            weekdays: weekdays,
            lastReadDay: key,
            daysAhead: daysAhead,
            calendar: calendar
        )
    }
}
