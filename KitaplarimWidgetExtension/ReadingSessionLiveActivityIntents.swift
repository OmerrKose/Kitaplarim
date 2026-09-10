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

@available(iOS 16.1, *)
public struct ToggleReadingSessionLiveActivityIntent: LiveActivityIntent {
    public static var title: LocalizedStringResource = "Okuma Seansını Duraklat / Devam Ettir"
    public static var description = IntentDescription("Canlı okuma seansını duraklatır veya devam ettirir.")

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult {
        for activity in Activity<ReadingSessionActivityAttributes>.activities {
            let state = activity.content.state
            let newPaused = !state.isPaused
            let elapsed = newPaused
                ? max(state.currentElapsedSeconds, Date().timeIntervalSince(activity.attributes.sessionStartDate))
                : state.currentElapsedSeconds
            let updatedState = ReadingSessionActivityAttributes.ContentState(
                isPaused: newPaused,
                currentElapsedSeconds: elapsed,
                currentPage: state.currentPage
            )
            await activity.update(.init(state: updatedState, staleDate: nil))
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
        for activity in Activity<ReadingSessionActivityAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
        return .result()
    }
}
#endif
