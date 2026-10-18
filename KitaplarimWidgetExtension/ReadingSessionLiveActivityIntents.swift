//
//  ReadingSessionLiveActivityIntents.swift
//  KitaplarimWidgetExtension
//
//  Created by Ömer Köse on 10.09.2026.
//

#if os(iOS)
import Foundation
import ActivityKit
import AppIntents

public struct LiveActivitySyncState: Codable, Sendable {
    public var bookIdString: String
    public var isPaused: Bool
    public var currentElapsedSeconds: TimeInterval
    public var currentPage: Int
    public var timerReferenceDate: Date
    public var didRequestEnd: Bool
    public var updatedAt: Date

    public static let storageKey = "kitaplarim_live_activity_state"
    public static let darwinNotificationName = "com.omerkose.Kitaplarim.liveActivityUpdated"

    public static func save(_ state: LiveActivitySyncState) {
        let defaults = UserDefaults(suiteName: "group.com.omerkose.Kitaplarim") ?? .standard
        if let data = try? JSONEncoder().encode(state) {
            defaults.set(data, forKey: storageKey)
            defaults.synchronize()
        }
        let center = CFNotificationCenterGetDarwinNotifyCenter()
        CFNotificationCenterPostNotification(center, CFNotificationName(darwinNotificationName as CFString), nil, nil, true)
    }

    public static func load() -> LiveActivitySyncState? {
        let defaults = UserDefaults(suiteName: "group.com.omerkose.Kitaplarim") ?? .standard
        guard let data = defaults.data(forKey: storageKey) else { return nil }
        return try? JSONDecoder().decode(LiveActivitySyncState.self, from: data)
    }

    public static func clear() {
        let defaults = UserDefaults(suiteName: "group.com.omerkose.Kitaplarim") ?? .standard
        defaults.removeObject(forKey: storageKey)
    }
}

@available(iOS 16.1, *)
public struct ToggleReadingSessionLiveActivityIntent: LiveActivityIntent {
    public static var title: LocalizedStringResource = "Okuma Seansını Duraklat / Devam Ettir"
    public static var description = IntentDescription("Canlı okuma seansını duraklatır veya devam ettirir.")

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult {
        let now = Date()
        for activity in Activity<ReadingSessionActivityAttributes>.activities {
            let state = activity.content.state
            let newPaused = !state.isPaused
            let elapsed: TimeInterval
            let refDate: Date
            if newPaused {
                elapsed = max(state.currentElapsedSeconds, now.timeIntervalSince(state.timerReferenceDate))
                refDate = now.addingTimeInterval(-elapsed)
            } else {
                elapsed = state.currentElapsedSeconds
                refDate = now.addingTimeInterval(-elapsed)
            }
            let updatedState = ReadingSessionActivityAttributes.ContentState(
                isPaused: newPaused,
                currentElapsedSeconds: elapsed,
                currentPage: state.currentPage,
                timerReferenceDate: refDate
            )
            await activity.update(.init(state: updatedState, staleDate: nil))
            LiveActivitySyncState.save(LiveActivitySyncState(
                bookIdString: activity.attributes.bookIdString,
                isPaused: newPaused,
                currentElapsedSeconds: elapsed,
                currentPage: state.currentPage,
                timerReferenceDate: refDate,
                didRequestEnd: false,
                updatedAt: now
            ))
        }
        return .result()
    }
}

@available(iOS 16.1, *)
public struct IncrementLiveActivityPageIntent: LiveActivityIntent {
    public static var title: LocalizedStringResource = "Seans Sayfasını İlerlet"
    public static var description = IntentDescription("Canlı okuma seansında okunan sayfayı artırır.")

    @Parameter(title: "Eklenecek Sayfa")
    public var pageDelta: Int

    public init() {
        self.pageDelta = 10
    }

    public init(delta: Int = 10) {
        self.pageDelta = delta
    }

    @MainActor
    public func perform() async throws -> some IntentResult {
        let now = Date()
        for activity in Activity<ReadingSessionActivityAttributes>.activities {
            let state = activity.content.state
            let maxPages = activity.attributes.totalPages > 0 ? activity.attributes.totalPages : Int.max
            let newPage = min(max(state.currentPage + pageDelta, 0), maxPages)
            let elapsed = state.isPaused
                ? state.currentElapsedSeconds
                : max(state.currentElapsedSeconds, now.timeIntervalSince(state.timerReferenceDate))
            let refDate = now.addingTimeInterval(-elapsed)

            let updatedState = ReadingSessionActivityAttributes.ContentState(
                isPaused: state.isPaused,
                currentElapsedSeconds: elapsed,
                currentPage: newPage,
                timerReferenceDate: refDate
            )
            await activity.update(.init(state: updatedState, staleDate: nil))

            if let bookUUID = UUID(uuidString: activity.attributes.bookIdString) {
                WidgetDataSyncService.shared.incrementPage(bookId: bookUUID, by: pageDelta)
            }

            LiveActivitySyncState.save(LiveActivitySyncState(
                bookIdString: activity.attributes.bookIdString,
                isPaused: state.isPaused,
                currentElapsedSeconds: elapsed,
                currentPage: newPage,
                timerReferenceDate: refDate,
                didRequestEnd: false,
                updatedAt: now
            ))
        }
        return .result()
    }
}

@available(iOS 16.1, *)
public struct EndReadingSessionLiveActivityIntent: LiveActivityIntent {
    public static var title: LocalizedStringResource = "Okuma Seansını Bitir"
    public static var description = IntentDescription("Canlı okuma seansını sonlandırır.")

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult {
        let now = Date()
        for activity in Activity<ReadingSessionActivityAttributes>.activities {
            let state = activity.content.state
            let elapsed = state.isPaused
                ? state.currentElapsedSeconds
                : max(state.currentElapsedSeconds, now.timeIntervalSince(state.timerReferenceDate))
            LiveActivitySyncState.save(LiveActivitySyncState(
                bookIdString: activity.attributes.bookIdString,
                isPaused: true,
                currentElapsedSeconds: elapsed,
                currentPage: state.currentPage,
                timerReferenceDate: now.addingTimeInterval(-elapsed),
                didRequestEnd: true,
                updatedAt: now
            ))
            await activity.end(nil, dismissalPolicy: .immediate)
        }
        return .result()
    }
}
#endif
