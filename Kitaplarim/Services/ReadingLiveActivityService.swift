//
//  ReadingLiveActivityService.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 10.09.2026.
//

#if canImport(ActivityKit)
import Foundation
import ActivityKit

@available(iOS 16.1, *)
@MainActor
final class ReadingLiveActivityService {
    static let shared = ReadingLiveActivityService()

    private var currentActivity: Activity<ReadingSessionActivityAttributes>? = nil

    private init() {}

    func startActivity(
        bookTitle: String,
        bookAuthor: String,
        startPage: Int,
        totalPages: Int,
        sessionStartDate: Date
    ) {
        let authInfo = ActivityAuthorizationInfo()
        guard authInfo.areActivitiesEnabled else {
            #if DEBUG
            print("[ReadingLiveActivityService] Live Activities disabled by user in Settings")
            #endif
            return
        }

        // Capture existing activities to end ONLY them (prevents race condition terminating new activity)
        let previousActivities = Activity<ReadingSessionActivityAttributes>.activities
        if !previousActivities.isEmpty {
            Task {
                for act in previousActivities {
                    await act.end(nil, dismissalPolicy: .immediate)
                }
            }
        }

        let attributes = ReadingSessionActivityAttributes(
            bookTitle: bookTitle,
            bookAuthor: bookAuthor,
            startPage: startPage,
            totalPages: totalPages,
            sessionStartDate: sessionStartDate
        )

        let initialContentState = ReadingSessionActivityAttributes.ContentState(
            isPaused: false,
            currentElapsedSeconds: 0,
            currentPage: startPage
        )

        do {
            let activity = try Activity.request(
                attributes: attributes,
                content: .init(state: initialContentState, staleDate: nil),
                pushType: nil
            )
            self.currentActivity = activity
            #if DEBUG
            print("[ReadingLiveActivityService] Successfully started Live Activity: \(activity.id)")
            #endif
        } catch {
            #if DEBUG
            print("[ReadingLiveActivityService] Failed to start Live Activity: \(error)")
            #endif
        }
    }

    func updateActivity(isPaused: Bool, currentElapsedSeconds: TimeInterval, currentPage: Int) {
        let activity = currentActivity ?? Activity<ReadingSessionActivityAttributes>.activities.first
        guard let activity else { return }
        self.currentActivity = activity

        let updatedContentState = ReadingSessionActivityAttributes.ContentState(
            isPaused: isPaused,
            currentElapsedSeconds: currentElapsedSeconds,
            currentPage: currentPage
        )

        Task {
            await activity.update(.init(state: updatedContentState, staleDate: nil))
        }
    }

    func endActivity() {
        let activity = currentActivity ?? Activity<ReadingSessionActivityAttributes>.activities.first
        self.currentActivity = nil

        Task {
            if let activity {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
            for act in Activity<ReadingSessionActivityAttributes>.activities {
                await act.end(nil, dismissalPolicy: .immediate)
            }
        }
    }
}
#endif
