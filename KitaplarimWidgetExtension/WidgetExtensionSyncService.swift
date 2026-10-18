//
//  WidgetDataSyncService.swift
//  KitaplarimWidgetExtension
//
//  Created by Ömer Köse on 31.08.2026.
//

import Foundation
import WidgetKit
#if canImport(ActivityKit)
import ActivityKit
#endif

final class WidgetDataSyncService: @unchecked Sendable {
    static let shared = WidgetDataSyncService()

    static let appGroupIdentifier = "group.com.omerkose.Kitaplarim"
    static let storageKey = "kitaplarim_widget_payload"
    static let lastReadBookIdKey = "kitaplarim_last_read_book_id"
    static let pendingWidgetPagesKey = "kitaplarim_pending_widget_pages"
    static let darwinNotificationName = "com.omerkose.Kitaplarim.widgetPageUpdated"

    private var userDefaults: UserDefaults {
        UserDefaults(suiteName: Self.appGroupIdentifier) ?? UserDefaults.standard
    }

    private init() {}

    /// Saves payload to App Group UserDefaults and triggers widget reload
    func savePayload(_ payload: WidgetSharedPayload) {
        if let encoded = try? JSONEncoder().encode(payload) {
            userDefaults.set(encoded, forKey: Self.storageKey)
            userDefaults.synchronize()
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    /// Loads the stored payload (fallback to placeholder if nil)
    func loadPayload() -> WidgetSharedPayload {
        let defaults = UserDefaults(suiteName: Self.appGroupIdentifier) ?? UserDefaults.standard
        guard let data = defaults.data(forKey: Self.storageKey),
              let payload = try? JSONDecoder().decode(WidgetSharedPayload.self, from: data) else {
            return .placeholder
        }

        let activeBookId = defaults.string(forKey: Self.lastReadBookIdKey)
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
    func incrementPage(bookId: UUID, by delta: Int) {
        let defaults = UserDefaults(suiteName: Self.appGroupIdentifier) ?? UserDefaults.standard
        defaults.set(bookId.uuidString, forKey: Self.lastReadBookIdKey)
        guard let data = defaults.data(forKey: Self.storageKey),
              let payload = try? JSONDecoder().decode(WidgetSharedPayload.self, from: data) else {
            return
        }

        var updatedReading = payload.currentlyReading
        if let index = updatedReading.firstIndex(where: { $0.id == bookId }) {
            let item = updatedReading[index]
            let newPage = min(max(item.currentPage + delta, 0), item.totalPages > 0 ? item.totalPages : Int.max)

            var pending = (defaults.dictionary(forKey: Self.pendingWidgetPagesKey) as? [String: Int]) ?? [:]
            pending[bookId.uuidString] = newPage
            defaults.set(pending, forKey: Self.pendingWidgetPagesKey)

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
                defaults.set(encoded, forKey: Self.storageKey)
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
            CFNotificationCenterPostNotification(center, CFNotificationName(Self.darwinNotificationName as CFString), nil, nil, true)
        }
    }
}
