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

    private var currentActivity: Any? = nil

    private init() {}

    func startActivity(
        bookTitle: String,
        bookAuthor: String,
        startPage: Int,
        totalPages: Int,
        sessionStartDate: Date
    ) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }

        // End any orphaned previous activity
        endActivity()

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
            let activity = try Activity<ReadingSessionActivityAttributes>.request(
                attributes: attributes,
                content: .init(state: initialContentState, staleDate: nil),
                pushType: nil
            )
            self.currentActivity = activity
        } catch {
            #if DEBUG
            print("[ReadingLiveActivityService] Failed to start Live Activity: \(error)")
            #endif
        }
    }

    func updateActivity(isPaused: Bool, currentElapsedSeconds: TimeInterval, currentPage: Int) {
        guard let activity = currentActivity as? Activity<ReadingSessionActivityAttributes> else { return }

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
        guard let activity = currentActivity as? Activity<ReadingSessionActivityAttributes> else { return }
        self.currentActivity = nil

        Task {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }
}
#endif
