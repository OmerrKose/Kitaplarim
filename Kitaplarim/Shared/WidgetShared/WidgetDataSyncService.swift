//
//  WidgetDataSyncService.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.08.2026.
//

import Foundation
import WidgetKit
import ActivityKit

public final class WidgetDataSyncService: @unchecked Sendable {
    public static let shared = WidgetDataSyncService()

    public static var appGroupIdentifier: String { WidgetSharedKeys.appGroupIdentifier }
    public static var storageKey: String { WidgetSharedKeys.payloadStorageKey }
    public static var lastReadBookIdKey: String { WidgetSharedKeys.lastReadBookIdKey }
    public static var pendingWidgetPagesKey: String { WidgetSharedKeys.pendingWidgetPagesKey }
    public static var darwinNotificationName: String { WidgetSharedKeys.widgetPageUpdatedDarwinNotification }
    public static var localNotificationName: Notification.Name { WidgetSharedKeys.widgetPageUpdatedNotification }

    public static var sharedContainerURL: URL? { WidgetSharedKeys.sharedContainerURL }
    public static var coversDirectoryURL: URL? { WidgetSharedKeys.coversDirectoryURL }

    public var userDefaults: UserDefaults { WidgetSharedKeys.sharedUserDefaults }

    public var debounceSyncTask: Task<Void, Never>?

    public init() {}

    public func markBookAsActiveRead(bookId: UUID) {
        userDefaults.set(bookId.uuidString, forKey: WidgetSharedKeys.lastReadBookIdKey)
    }

    public func clearPendingPage(for bookId: UUID) {
        let defaults = userDefaults
        if var pending = defaults.dictionary(forKey: WidgetSharedKeys.pendingWidgetPagesKey) as? [String: Int] {
            pending.removeValue(forKey: bookId.uuidString)
            defaults.set(pending, forKey: WidgetSharedKeys.pendingWidgetPagesKey)
        }
    }

    /// Saves payload to App Group UserDefaults and triggers widget reload
    public func savePayload(_ payload: WidgetSharedPayload) {
        if let encoded = try? JSONEncoder().encode(payload) {
            userDefaults.set(encoded, forKey: WidgetSharedKeys.payloadStorageKey)
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    private func storedPayload() -> WidgetSharedPayload? {
        guard let data = userDefaults.data(forKey: WidgetSharedKeys.payloadStorageKey) else { return nil }
        return try? JSONDecoder().decode(WidgetSharedPayload.self, from: data)
    }

    /// Mutates the stored entry for `bookId`, stamps `lastUpdated` and saves; returns the updated entry, or nil (nothing saved) when the book isn't in the payload.
    @discardableResult
    func updateStoredReadingItem(
        bookId: UUID,
        _ mutate: (inout CurrentlyReadingWidgetData) -> Void
    ) -> CurrentlyReadingWidgetData? {
        guard var payload = storedPayload(),
              let index = payload.currentlyReading.firstIndex(where: { $0.id == bookId }) else {
            return nil
        }
        mutate(&payload.currentlyReading[index])
        payload.lastUpdated = Date()
        savePayload(payload)
        return payload.currentlyReading[index]
    }

    /// Loads the stored payload (fallback to placeholder if nil)
    public func loadPayload() -> WidgetSharedPayload {
        guard var payload = storedPayload() else { return .placeholder }

        let activeBookId = userDefaults.string(forKey: WidgetSharedKeys.lastReadBookIdKey)
        if let activeBookId, let index = payload.currentlyReading.firstIndex(where: { $0.id.uuidString == activeBookId }), index > 0 {
            let active = payload.currentlyReading.remove(at: index)
            payload.currentlyReading.insert(active, at: 0)
        }
        return payload
    }

    /// Directly increments progress for interactive AppIntent
    @MainActor
    public func incrementPage(bookId: UUID, by delta: Int) {
        let defaults = userDefaults
        defaults.set(bookId.uuidString, forKey: WidgetSharedKeys.lastReadBookIdKey)

        guard let updated = updateStoredReadingItem(bookId: bookId, { item in
            item.currentPage = min(max(item.currentPage + delta, 0), item.totalPages > 0 ? item.totalPages : Int.max)
        }) else { return }
        let newPage = updated.currentPage

        var pending = (defaults.dictionary(forKey: WidgetSharedKeys.pendingWidgetPagesKey) as? [String: Int]) ?? [:]
        pending[bookId.uuidString] = newPage
        defaults.set(pending, forKey: WidgetSharedKeys.pendingWidgetPagesKey)

        let now = Date()
        for activity in Activity<ReadingSessionActivityAttributes>.activities where activity.attributes.bookIdString == bookId.uuidString {
            let state = activity.content.state
            let elapsed = state.isPaused
                ? state.currentElapsedSeconds
                : max(state.currentElapsedSeconds, now.timeIntervalSince(state.timerReferenceDate))
            let updatedState = ReadingSessionActivityAttributes.ContentState(
                isPaused: state.isPaused,
                currentElapsedSeconds: elapsed,
                currentPage: newPage,
                timerReferenceDate: now.addingTimeInterval(-elapsed)
            )
            Task {
                await activity.update(.init(state: updatedState, staleDate: nil))
            }
        }

        let center = CFNotificationCenterGetDarwinNotifyCenter()
        CFNotificationCenterPostNotification(center, CFNotificationName(WidgetSharedKeys.widgetPageUpdatedDarwinNotification as CFString), nil, nil, true)
        NotificationCenter.default.post(name: WidgetSharedKeys.widgetPageUpdatedNotification, object: nil, userInfo: ["bookId": bookId, "newPage": newPage])
    }
}
