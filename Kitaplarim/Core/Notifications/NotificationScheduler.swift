//
//  NotificationScheduler.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.10.2026.
//

import Foundation
import UserNotifications

public struct DailyReminderScheduleItem: Equatable, Sendable {
    public let identifier: String
    public let date: Date
    public let dateComponents: DateComponents

    public init(identifier: String, date: Date, dateComponents: DateComponents) {
        self.identifier = identifier
        self.date = date
        self.dateComponents = dateComponents
    }
}

nonisolated public struct ReminderWeekday: OptionSet, Sendable, Equatable, Hashable {
    public let rawValue: Int

    public init(rawValue: Int) {
        self.rawValue = rawValue
    }

    public static let monday    = ReminderWeekday(rawValue: 1 << 0) // 1
    public static let tuesday   = ReminderWeekday(rawValue: 1 << 1) // 2
    public static let wednesday = ReminderWeekday(rawValue: 1 << 2) // 4
    public static let thursday  = ReminderWeekday(rawValue: 1 << 3) // 8
    public static let friday    = ReminderWeekday(rawValue: 1 << 4) // 16
    public static let saturday  = ReminderWeekday(rawValue: 1 << 5) // 32
    public static let sunday    = ReminderWeekday(rawValue: 1 << 6) // 64

    public static let all: ReminderWeekday = [
        .monday, .tuesday, .wednesday, .thursday, .friday, .saturday, .sunday
    ] // 127

    /// Turkish week starting Monday
    public static let allCases: [ReminderWeekday] = [
        .monday, .tuesday, .wednesday, .thursday, .friday, .saturday, .sunday
    ]

    public var shortName: String {
        switch self {
        case .monday: return "Pzt"
        case .tuesday: return "Sal"
        case .wednesday: return "Çar"
        case .thursday: return "Per"
        case .friday: return "Cum"
        case .saturday: return "Cmt"
        case .sunday: return "Paz"
        default: return ""
        }
    }

    public var fullName: String {
        switch self {
        case .monday: return "Pazartesi"
        case .tuesday: return "Salı"
        case .wednesday: return "Çarşamba"
        case .thursday: return "Perşembe"
        case .friday: return "Cuma"
        case .saturday: return "Cumartesi"
        case .sunday: return "Pazar"
        default: return ""
        }
    }

    public static func from(calendarWeekday: Int) -> ReminderWeekday? {
        switch calendarWeekday {
        case 1: return .sunday
        case 2: return .monday
        case 3: return .tuesday
        case 4: return .wednesday
        case 5: return .thursday
        case 6: return .friday
        case 7: return .saturday
        default: return nil
        }
    }

    public static func from(date: Date, calendar: Calendar = .current) -> ReminderWeekday {
        let weekday = calendar.component(.weekday, from: date)
        return from(calendarWeekday: weekday) ?? .monday
    }

    public func contains(date: Date, calendar: Calendar = .current) -> Bool {
        let day = Self.from(date: date, calendar: calendar)
        return self.contains(day)
    }

    public var summaryDescription: String {
        if self == .all {
            return "Her gün"
        }
        let names = Self.allCases.filter { self.contains($0) }.map(\.shortName)
        return names.joined(separator: ", ")
    }

    public func summaryText(hour: Int, minute: Int) -> String {
        let timeString = String(format: "%02d:%02d", hour, minute)
        if self == .all {
            return "Her gün \(timeString)"
        } else {
            return "\(summaryDescription) · \(timeString)"
        }
    }
}

@MainActor
public final class NotificationScheduler: NSObject, UNUserNotificationCenterDelegate {
    public static let shared = NotificationScheduler()

    public static let dailyReminderPrefix = "daily-reading-reminder-"
    public static let dailyReminderBaseIdentifier = "daily-reading-reminder"
    public static let dailyReminderIdentifier = "daily-reading-reminder"
    public static let loanReminderPrefix = "loan-"

    // Legacy identifiers cleaned up on reschedule
    public static let legacyDailyReminderIdentifier = "com.kitaplarim.dailyReadingReminder"
    public static let legacyLoanReminderPrefix = "com.kitaplarim.loanReminder."

    private var isDelegateConfigured = false

    private override init() {
        super.init()
    }

    // MARK: - Delegate Setup

    /// Configures the UNUserNotificationCenter delegate exactly once.
    public func configureDelegate() {
        guard !isDelegateConfigured else { return }
        isDelegateConfigured = true
        UNUserNotificationCenter.current().delegate = self
        AppLog.notifications.info("UNUserNotificationCenter delegate configured")
    }

    // MARK: - Foreground Presentation

    nonisolated public func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        AppLog.notifications.info("Ön planda bildirim gösteriliyor: \(notification.request.identifier)")
        return [.banner, .sound]
    }

    // MARK: - Authorization

    public enum PermissionResult: Equatable {
        case granted
        case denied
    }

    /// Checks current authorization status.
    /// If `.notDetermined`, prompts the system permission dialog.
    /// If `.denied`, returns `.denied` immediately without re-prompting.
    public func checkAndRequestPermission() async -> PermissionResult {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return .granted
        case .denied:
            AppLog.notifications.warning("Bildirim izni kapalı.")
            return .denied
        case .notDetermined:
            do {
                let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
                AppLog.notifications.info("Bildirim izni sonucu: \(granted)")
                return granted ? .granted : .denied
            } catch {
                AppLog.notifications.error("Bildirim izni istenirken hata oluştu: \(error.localizedDescription)")
                return .denied
            }
        @unknown default:
            return .denied
        }
    }

    /// Requests UNUserNotificationCenter authorization only when the user enables a reminder.
    @discardableResult
    public func requestAuthorizationIfNeeded() async -> Bool {
        await checkAndRequestPermission() == .granted
    }

    /// Checks whether notifications are currently authorized without prompting.
    public func isAuthorized() async -> Bool {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return true
        default:
            return false
        }
    }

    // MARK: - Pure Scheduling Plan Helpers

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

    // MARK: - Debug Logging

    private func logPendingNotifications(context: String) async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        let identifiers = pending.map(\.identifier).sorted()
        AppLog.notifications.info("[\(context)] Bekleyen bildirimler (\(identifiers.count)): \(identifiers.joined(separator: ", "))")
    }

    // MARK: - Daily Reading Reminder

    /// Schedules individual dated reading reminders for the next 7 days.
    /// Guarantees exactly ONE pending request per reminder kind with fixed identifiers.
    public func scheduleDailyReminder(
        hour: Int,
        minute: Int,
        weekdays: ReminderWeekday? = nil,
        startingTomorrow: Bool = false
    ) async {
        guard await requestAuthorizationIfNeeded() else { return }

        let center = UNUserNotificationCenter.current()
        await removeAllPendingDailyReminders(from: center)

        let today = Date()
        let lastReadDay: String? = startingTomorrow ? Self.dayKey(for: today) : UserDefaults.standard.string(forKey: "lastReadDay")

        let storedMask = UserDefaults.standard.integer(forKey: "dailyReminderWeekdays")
        let activeWeekdays = weekdays ?? (storedMask > 0 ? ReminderWeekday(rawValue: storedMask) : .all)

        let plan = Self.calculateDailyReminderPlan(
            now: today,
            hour: hour,
            minute: minute,
            weekdays: activeWeekdays,
            lastReadDay: lastReadDay,
            // 30 dated requests (iOS allows 64 pending): reminders keep coming even if the app
            // isn't opened for weeks; the window is refreshed on every foreground.
            daysAhead: 30
        )

        let content = UNMutableNotificationContent()
        content.title = "Kitaplarım"
        content.body = "Bugün henüz okumadın — seriyi korumak için birkaç sayfa?"
        content.sound = .default

        for item in plan {
            let trigger = UNCalendarNotificationTrigger(dateMatching: item.dateComponents, repeats: false)
            let request = UNNotificationRequest(identifier: item.identifier, content: content, trigger: trigger)
            try? await center.add(request)
        }

        await logPendingNotifications(context: "scheduleDailyReminder")
    }

    /// Cancels all scheduled daily reading reminders.
    public func cancelDailyReminder() {
        let center = UNUserNotificationCenter.current()
        var identifiers = [Self.dailyReminderBaseIdentifier, Self.legacyDailyReminderIdentifier]
        for offset in 0...30 {
            identifiers.append("\(Self.legacyDailyReminderIdentifier).day.\(offset)")
        }
        center.removePendingNotificationRequests(withIdentifiers: identifiers)

        Task { @MainActor in
            await removeAllPendingDailyReminders(from: center)
            await logPendingNotifications(context: "cancelDailyReminder")
        }
    }

    /// Called when reading activity is recorded today.
    /// Cancels today's pending notification and re-schedules the remaining days starting tomorrow.
    public func handleReadingActivityRecordedToday() async {
        let todayKey = Self.dayKey(for: Date())
        UserDefaults.standard.set(todayKey, forKey: "lastReadDay")

        let center = UNUserNotificationCenter.current()
        let todayId = Self.dailyReminderIdentifier(forDayKey: todayKey)
        center.removePendingNotificationRequests(withIdentifiers: [
            todayId,
            Self.dailyReminderBaseIdentifier,
            Self.legacyDailyReminderIdentifier,
            "\(Self.legacyDailyReminderIdentifier).day.0"
        ])

        let defaults = UserDefaults.standard
        let isEnabled = defaults.bool(forKey: "dailyReminderEnabled")
        guard isEnabled else {
            await logPendingNotifications(context: "handleReadingActivityRecordedToday (disabled)")
            return
        }

        let hour = defaults.object(forKey: "dailyReminderHour") != nil ? defaults.integer(forKey: "dailyReminderHour") : 20
        let minute = defaults.object(forKey: "dailyReminderMinute") != nil ? defaults.integer(forKey: "dailyReminderMinute") : 0
        let storedMask = defaults.integer(forKey: "dailyReminderWeekdays")
        let weekdays = storedMask > 0 ? ReminderWeekday(rawValue: storedMask) : .all

        await scheduleDailyReminder(hour: hour, minute: minute, weekdays: weekdays, startingTomorrow: true)
    }

    /// Refreshes daily reminders on app foreground so the 7-day schedule rolls forward cleanly.
    public func refreshDailyReminderScheduleIfNeeded() async {
        let defaults = UserDefaults.standard
        guard defaults.bool(forKey: "dailyReminderEnabled") else { return }
        guard await isAuthorized() else { return }

        let hour = defaults.object(forKey: "dailyReminderHour") != nil ? defaults.integer(forKey: "dailyReminderHour") : 20
        let minute = defaults.object(forKey: "dailyReminderMinute") != nil ? defaults.integer(forKey: "dailyReminderMinute") : 0
        let storedMask = defaults.integer(forKey: "dailyReminderWeekdays")
        let weekdays = storedMask > 0 ? ReminderWeekday(rawValue: storedMask) : .all

        await scheduleDailyReminder(hour: hour, minute: minute, weekdays: weekdays, startingTomorrow: false)
    }

    private func removeAllPendingDailyReminders(from center: UNUserNotificationCenter) async {
        let pending = await center.pendingNotificationRequests()
        let toRemove = pending.map(\.identifier).filter { id in
            id.hasPrefix(Self.dailyReminderPrefix) ||
            id == Self.dailyReminderBaseIdentifier ||
            id.hasPrefix(Self.legacyDailyReminderIdentifier)
        }
        var identifiers = Set(toRemove)
        identifiers.insert(Self.dailyReminderBaseIdentifier)
        identifiers.insert(Self.legacyDailyReminderIdentifier)
        for offset in 0...30 {
            identifiers.insert("\(Self.legacyDailyReminderIdentifier).day.\(offset)")
        }
        center.removePendingNotificationRequests(withIdentifiers: Array(identifiers))
    }

    // MARK: - Loan Reminders

    /// Schedules a loan due date reminder with fixed identifier `loan-<bookId>`.
    public func scheduleLoanReminder(bookId: UUID, title: String, borrower: String, date: Date) async {
        guard await requestAuthorizationIfNeeded() else { return }

        let identifier = Self.loanReminderIdentifier(for: bookId)
        let legacyIdentifier = "\(Self.legacyLoanReminderPrefix)\(bookId.uuidString)"
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [identifier, legacyIdentifier])

        guard date > Date() else {
            await logPendingNotifications(context: "scheduleLoanReminder (past date)")
            return
        }

        let content = UNMutableNotificationContent()
        content.title = "Ödünç Hatırlatıcısı"
        content.body = "“\(title)” kitabının \(borrower) tarafından iade tarihi geldi."
        content.sound = .default

        let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)

        do {
            try await center.add(request)
            AppLog.notifications.info("Ödünç hatırlatıcısı planlandı: \(bookId) - \(date)")
        } catch {
            AppLog.notifications.error("Ödünç hatırlatıcısı planlanamadı: \(error.localizedDescription)")
        }

        await logPendingNotifications(context: "scheduleLoanReminder")
    }

    /// Cancels a loan reminder for the given book ID.
    public func cancelLoanReminder(bookId: UUID) {
        let identifier = Self.loanReminderIdentifier(for: bookId)
        let legacyIdentifier = "\(Self.legacyLoanReminderPrefix)\(bookId.uuidString)"
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [identifier, legacyIdentifier])
        AppLog.notifications.info("Ödünç hatırlatıcısı iptal edildi: \(bookId)")
        Task { @MainActor in
            await self.logPendingNotifications(context: "cancelLoanReminder")
        }
    }

    // MARK: - Static Forwarding Helpers

    public static func scheduleLoanReminder(bookId: UUID, title: String, borrower: String, date: Date) {
        Task { @MainActor in
            await shared.scheduleLoanReminder(bookId: bookId, title: title, borrower: borrower, date: date)
        }
    }

    public static func cancelLoanReminder(bookId: UUID) {
        shared.cancelLoanReminder(bookId: bookId)
    }
}
