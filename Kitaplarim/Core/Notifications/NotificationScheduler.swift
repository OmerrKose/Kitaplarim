//
//  NotificationScheduler.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.10.2026.
//

import Foundation
import UserNotifications

@MainActor
public final class NotificationScheduler {
    public static let shared = NotificationScheduler()

    public static let dailyReminderIdentifier = "com.kitaplarim.dailyReadingReminder"
    public static let loanReminderPrefix = "com.kitaplarim.loanReminder."

    private init() {}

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
            AppLog.general.warning("Bildirim izni kapalı.")
            return .denied
        case .notDetermined:
            do {
                let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
                AppLog.general.info("Bildirim izni sonucu: \(granted)")
                return granted ? .granted : .denied
            } catch {
                AppLog.general.error("Bildirim izni istenirken hata oluştu: \(error.localizedDescription)")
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

    // MARK: - Daily Reading Reminder

    /// Schedules repeating daily reading reminder at the given hour and minute.
    /// If `startingTomorrow` is true (e.g. user has already read today), today's notification is skipped.
    public func scheduleDailyReminder(hour: Int, minute: Int, startingTomorrow: Bool = false) async {
        guard await requestAuthorizationIfNeeded() else { return }

        let center = UNUserNotificationCenter.current()
        cancelDailyReminder()

        let content = UNMutableNotificationContent()
        content.title = "Kitaplarım"
        content.body = "Bugün henüz okumadın — seriyi korumak için birkaç sayfa?"
        content.sound = .default

        let calendar = Calendar.current
        let today = Date()

        // Schedule next 14 individual days starting from today (or tomorrow if user already read today)
        // This ensures exact daily delivery while enabling skipping today cleanly offline.
        let startOffset = startingTomorrow ? 1 : 0
        for offset in startOffset...14 {
            guard let targetDate = calendar.date(byAdding: .day, value: offset, to: today),
                  let fireDate = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: targetDate) else {
                continue
            }
            if fireDate <= today {
                // If the target time for today has already passed, skip today
                continue
            }

            let comps = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            let requestId = "\(Self.dailyReminderIdentifier).day.\(offset)"
            let request = UNNotificationRequest(identifier: requestId, content: content, trigger: trigger)

            try? await center.add(request)
        }

        // Also schedule a perpetual repeating trigger as a long-term fallback
        var repeatingComps = DateComponents()
        repeatingComps.hour = hour
        repeatingComps.minute = minute
        let repeatingTrigger = UNCalendarNotificationTrigger(dateMatching: repeatingComps, repeats: true)
        let repeatingRequest = UNNotificationRequest(
            identifier: Self.dailyReminderIdentifier,
            content: content,
            trigger: repeatingTrigger
        )
        // If starting tomorrow and today's trigger time is still in the future, remove today's pending request
        try? await center.add(repeatingRequest)
        if startingTomorrow {
            center.removePendingNotificationRequests(withIdentifiers: [Self.dailyReminderIdentifier])
        }
    }

    /// Cancels all scheduled daily reading reminders.
    public func cancelDailyReminder() {
        let center = UNUserNotificationCenter.current()
        var identifiers = [Self.dailyReminderIdentifier]
        for offset in 0...30 {
            identifiers.append("\(Self.dailyReminderIdentifier).day.\(offset)")
        }
        center.removePendingNotificationRequests(withIdentifiers: identifiers)
    }

    /// Called when reading activity is recorded today.
    /// Cancels today's pending notification and re-schedules starting tomorrow.
    public func handleReadingActivityRecordedToday() async {
        let center = UNUserNotificationCenter.current()
        // Remove today's pending requests immediately
        center.removePendingNotificationRequests(withIdentifiers: [
            Self.dailyReminderIdentifier,
            "\(Self.dailyReminderIdentifier).day.0"
        ])

        let defaults = UserDefaults.standard
        let isEnabled = defaults.bool(forKey: "dailyReminderEnabled")
        guard isEnabled else { return }

        let hour = defaults.object(forKey: "dailyReminderHour") != nil ? defaults.integer(forKey: "dailyReminderHour") : 20
        let minute = defaults.object(forKey: "dailyReminderMinute") != nil ? defaults.integer(forKey: "dailyReminderMinute") : 0

        await scheduleDailyReminder(hour: hour, minute: minute, startingTomorrow: true)
    }

    // MARK: - Loan Reminders (agreed with Loans agent)

    /// Schedules a loan due date reminder.
    public func scheduleLoanReminder(bookId: UUID, title: String, borrower: String, date: Date) async {
        guard await requestAuthorizationIfNeeded() else { return }

        let identifier = "\(Self.loanReminderPrefix)\(bookId.uuidString)"
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [identifier])

        guard date > Date() else { return }

        let content = UNMutableNotificationContent()
        content.title = "Ödünç Hatırlatıcısı"
        content.body = "“\(title)” kitabının \(borrower) tarafından iade tarihi geldi."
        content.sound = .default

        let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)

        do {
            try await center.add(request)
            AppLog.general.info("Ödünç hatırlatıcısı planlandı: \(bookId) - \(date)")
        } catch {
            AppLog.general.error("Ödünç hatırlatıcısı planlanamadı: \(error.localizedDescription)")
        }
    }

    /// Cancels a loan reminder for the given book ID.
    public func cancelLoanReminder(bookId: UUID) {
        let identifier = "\(Self.loanReminderPrefix)\(bookId.uuidString)"
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [identifier])
        AppLog.general.info("Ödünç hatırlatıcısı iptal edildi: \(bookId)")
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
