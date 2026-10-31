//
//  WidgetDataSyncService.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.08.2026.
//

import Foundation
import WidgetKit
#if canImport(ActivityKit)
import ActivityKit
#endif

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
            userDefaults.synchronize()
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    /// Loads the stored payload (fallback to placeholder if nil)
    public func loadPayload() -> WidgetSharedPayload {
        let defaults = userDefaults
        guard let data = defaults.data(forKey: WidgetSharedKeys.payloadStorageKey),
              let payload = try? JSONDecoder().decode(WidgetSharedPayload.self, from: data) else {
            return .placeholder
        }

        let activeBookId = defaults.string(forKey: WidgetSharedKeys.lastReadBookIdKey)
        if let activeBookId, let index = payload.currentlyReading.firstIndex(where: { $0.id.uuidString == activeBookId }), index > 0 {
            var reordered = payload.currentlyReading
            let active = reordered.remove(at: index)
            reordered.insert(active, at: 0)
            return WidgetSharedPayload(
                currentlyReading: reordered,
                goal: payload.goal,
                quotes: payload.quotes,
                lastUpdated: payload.lastUpdated
            )
        }
        return payload
    }

    /// Directly increments progress for interactive AppIntent
    @MainActor
    public func incrementPage(bookId: UUID, by delta: Int) {
        let defaults = userDefaults
        defaults.set(bookId.uuidString, forKey: WidgetSharedKeys.lastReadBookIdKey)
        guard let data = defaults.data(forKey: WidgetSharedKeys.payloadStorageKey),
              let payload = try? JSONDecoder().decode(WidgetSharedPayload.self, from: data) else {
            return
        }

        var updatedReading = payload.currentlyReading
        if let index = updatedReading.firstIndex(where: { $0.id == bookId }) {
            let item = updatedReading[index]
            let newPage = min(max(item.currentPage + delta, 0), item.totalPages > 0 ? item.totalPages : Int.max)

            var pending = (defaults.dictionary(forKey: WidgetSharedKeys.pendingWidgetPagesKey) as? [String: Int]) ?? [:]
            pending[bookId.uuidString] = newPage
            defaults.set(pending, forKey: WidgetSharedKeys.pendingWidgetPagesKey)

            updatedReading[index] = CurrentlyReadingWidgetData(
                id: item.id,
                title: item.title,
                author: item.author,
                currentPage: newPage,
                totalPages: item.totalPages,
                coverImageData: item.coverImageData,
                coverFilename: item.coverFilename,
                genre: item.genre
            )

            let newPayload = WidgetSharedPayload(
                currentlyReading: updatedReading,
                goal: payload.goal,
                quotes: payload.quotes,
                lastUpdated: Date()
            )

            if let encoded = try? JSONEncoder().encode(newPayload) {
                defaults.set(encoded, forKey: WidgetSharedKeys.payloadStorageKey)
                defaults.synchronize()
                WidgetCenter.shared.reloadAllTimelines()
            }

            #if canImport(ActivityKit)
            if #available(iOS 16.1, *) {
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
            }
            #endif

            let center = CFNotificationCenterGetDarwinNotifyCenter()
            CFNotificationCenterPostNotification(center, CFNotificationName(WidgetSharedKeys.widgetPageUpdatedDarwinNotification as CFString), nil, nil, true)
            NotificationCenter.default.post(name: WidgetSharedKeys.widgetPageUpdatedNotification, object: nil, userInfo: ["bookId": bookId, "newPage": newPage])
        }
    }
}
