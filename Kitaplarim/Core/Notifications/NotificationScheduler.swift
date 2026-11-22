//
//  NotificationScheduler.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.10.2026.
//

import Foundation
import UserNotifications

nonisolated enum ReminderDefaultsKey {
    static let enabled = "dailyReminderEnabled"
    static let hour = "dailyReminderHour"
    static let minute = "dailyReminderMinute"
    static let weekdays = "dailyReminderWeekdays"
    static let lastReadDay = "lastReadDay"
}

@MainActor
public final class NotificationScheduler: NSObject, UNUserNotificationCenterDelegate {
    public static let shared = NotificationScheduler()

    private struct DailyReminderSettings {
        let hour: Int
        let minute: Int
        let weekdays: ReminderWeekday

        static func stored(_ defaults: UserDefaults = .standard) -> Self {
            let hour = defaults.object(forKey: ReminderDefaultsKey.hour) != nil ? defaults.integer(forKey: ReminderDefaultsKey.hour) : 20
            let minute = defaults.object(forKey: ReminderDefaultsKey.minute) != nil ? defaults.integer(forKey: ReminderDefaultsKey.minute) : 0
            let mask = defaults.integer(forKey: ReminderDefaultsKey.weekdays)
            return Self(hour: hour, minute: minute, weekdays: mask > 0 ? ReminderWeekday(rawValue: mask) : .all)
        }
    }

    /// Fixed identifiers from older app versions, always removed when daily reminders are rescheduled or cancelled.
    private static let legacyDailyIdentifiers: Set<String> = {
        let legacy = NotificationPlanBuilder.legacyDailyReminderIdentifier
        var identifiers: Set<String> = [NotificationPlanBuilder.dailyReminderBaseIdentifier, legacy]
        for offset in 0...30 {
            identifiers.insert("\(legacy).day.\(offset)")
        }
        return identifiers
    }()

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

    // MARK: - Debug Logging

    private func logPendingNotifications(context: String) async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        let identifiers = pending.map(\.identifier).sorted()
        AppLog.notifications.info("[\(context)] Bekleyen bildirimler (\(identifiers.count)): \(identifiers.joined(separator: ", "))")
    }

    // MARK: - Daily Reading Reminder

    /// Schedules individual dated reading reminders for the next 30 days.
    /// Guarantees exactly ONE pending request per reminder kind with fixed identifiers.
    public func scheduleDailyReminder(
        hour: Int,
        minute: Int,
        weekdays: ReminderWeekday,
        startingTomorrow: Bool = false
    ) async {
        guard await requestAuthorizationIfNeeded() else { return }

        let center = UNUserNotificationCenter.current()
        await removeAllPendingDailyReminders(from: center)

        let today = Date()
        let lastReadDay: String? = startingTomorrow ? NotificationPlanBuilder.dayKey(for: today) : UserDefaults.standard.string(forKey: ReminderDefaultsKey.lastReadDay)

        let plan = NotificationPlanBuilder.calculateDailyReminderPlan(
            now: today,
            hour: hour,
            minute: minute,
            weekdays: weekdays,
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
        Task { @MainActor in
            await removeAllPendingDailyReminders(from: UNUserNotificationCenter.current())
            await logPendingNotifications(context: "cancelDailyReminder")
        }
    }

    /// Called when reading activity is recorded today.
    /// Cancels today's pending notification and re-schedules the remaining days starting tomorrow.
    public func handleReadingActivityRecordedToday() async {
        let todayKey = NotificationPlanBuilder.dayKey(for: Date())
        UserDefaults.standard.set(todayKey, forKey: ReminderDefaultsKey.lastReadDay)

        let center = UNUserNotificationCenter.current()
        let todayId = NotificationPlanBuilder.dailyReminderIdentifier(forDayKey: todayKey)
        center.removePendingNotificationRequests(withIdentifiers: [
            todayId,
            NotificationPlanBuilder.dailyReminderBaseIdentifier,
            NotificationPlanBuilder.legacyDailyReminderIdentifier,
            "\(NotificationPlanBuilder.legacyDailyReminderIdentifier).day.0"
        ])

        guard UserDefaults.standard.bool(forKey: ReminderDefaultsKey.enabled) else {
            await logPendingNotifications(context: "handleReadingActivityRecordedToday (disabled)")
            return
        }

        await scheduleStoredDailyReminder(startingTomorrow: true)
    }

    /// Refreshes daily reminders on app foreground so the 30-day schedule rolls forward cleanly.
    public func refreshDailyReminderScheduleIfNeeded() async {
        guard UserDefaults.standard.bool(forKey: ReminderDefaultsKey.enabled) else { return }
        guard await isAuthorized() else { return }

        await scheduleStoredDailyReminder(startingTomorrow: false)
    }

    private func scheduleStoredDailyReminder(startingTomorrow: Bool) async {
        let settings = DailyReminderSettings.stored()
        await scheduleDailyReminder(
            hour: settings.hour,
            minute: settings.minute,
            weekdays: settings.weekdays,
            startingTomorrow: startingTomorrow
        )
    }

    private func removeAllPendingDailyReminders(from center: UNUserNotificationCenter) async {
        let pending = await center.pendingNotificationRequests()
        var identifiers = Self.legacyDailyIdentifiers
        for id in pending.map(\.identifier) where id.hasPrefix(NotificationPlanBuilder.dailyReminderPrefix)
            || id.hasPrefix(NotificationPlanBuilder.legacyDailyReminderIdentifier) {
            identifiers.insert(id)
        }
        center.removePendingNotificationRequests(withIdentifiers: Array(identifiers))
    }

    // MARK: - Loan Reminders

    /// Schedules a loan due date reminder with fixed identifier `loan-<bookId>`.
    public func scheduleLoanReminder(bookId: UUID, title: String, borrower: String, date: Date) async {
        guard await requestAuthorizationIfNeeded() else { return }

        let identifier = NotificationPlanBuilder.loanReminderIdentifier(for: bookId)
        let legacyIdentifier = "\(NotificationPlanBuilder.legacyLoanReminderPrefix)\(bookId.uuidString)"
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
        let identifier = NotificationPlanBuilder.loanReminderIdentifier(for: bookId)
        let legacyIdentifier = "\(NotificationPlanBuilder.legacyLoanReminderPrefix)\(bookId.uuidString)"
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [identifier, legacyIdentifier])
        AppLog.notifications.info("Ödünç hatırlatıcısı iptal edildi: \(bookId)")
        Task { @MainActor in
            await self.logPendingNotifications(context: "cancelLoanReminder")
        }
    }

}
