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
        bookId: UUID = UUID(),
        bookTitle: String,
        bookAuthor: String,
        startPage: Int,
        totalPages: Int,
        sessionStartDate: Date,
        coverFilename: String? = nil
    ) {
        LiveActivitySyncState.clear()
        let authInfo = ActivityAuthorizationInfo()
        guard authInfo.areActivitiesEnabled else {
            #if DEBUG
            print("[ReadingLiveActivityService] Live Activities disabled by user in Settings")
            #endif
            return
        }

        let previousActivities = Activity<ReadingSessionActivityAttributes>.activities
        if !previousActivities.isEmpty {
            Task {
                for act in previousActivities {
                    await act.end(nil, dismissalPolicy: .immediate)
                }
            }
        }

        let resolvedCover = coverFilename ?? {
            let file = "cover_\(bookId.uuidString).jpg"
            if let dir = WidgetDataSyncService.coversDirectoryURL,
               FileManager.default.fileExists(atPath: dir.appendingPathComponent(file).path) {
                return file
            }
            return nil
        }()

        let attributes = ReadingSessionActivityAttributes(
            bookIdString: bookId.uuidString,
            bookTitle: bookTitle,
            bookAuthor: bookAuthor,
            startPage: startPage,
            totalPages: totalPages,
            sessionStartDate: sessionStartDate,
            coverFilename: resolvedCover
        )

        let initialContentState = ReadingSessionActivityAttributes.ContentState(
            isPaused: false,
            currentElapsedSeconds: 0,
            currentPage: startPage,
            timerReferenceDate: sessionStartDate
        )

        do {
            let activity = try Activity.request(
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
        let activity = currentActivity ?? Activity<ReadingSessionActivityAttributes>.activities.first
        guard let activity else { return }
        self.currentActivity = activity

        let now = Date()
        let refDate = now.addingTimeInterval(-max(0, currentElapsedSeconds))
        let updatedContentState = ReadingSessionActivityAttributes.ContentState(
            isPaused: isPaused,
            currentElapsedSeconds: currentElapsedSeconds,
            currentPage: currentPage,
            timerReferenceDate: refDate
        )

        LiveActivitySyncState.save(LiveActivitySyncState(
            bookIdString: activity.attributes.bookIdString,
            isPaused: isPaused,
            currentElapsedSeconds: currentElapsedSeconds,
            currentPage: currentPage,
            timerReferenceDate: refDate,
            didRequestEnd: false,
            updatedAt: now
        ))

        Task {
            await activity.update(.init(state: updatedContentState, staleDate: nil))
        }
    }

    func syncCurrentPageIfMatching(bookId: UUID, currentPage: Int) {
        let activity = currentActivity ?? Activity<ReadingSessionActivityAttributes>.activities.first
        guard let activity, activity.attributes.bookIdString == bookId.uuidString else { return }
        let state = activity.content.state
        let now = Date()
        let elapsed = state.isPaused
            ? state.currentElapsedSeconds
            : max(state.currentElapsedSeconds, now.timeIntervalSince(state.timerReferenceDate))
        updateActivity(isPaused: state.isPaused, currentElapsedSeconds: elapsed, currentPage: currentPage)
    }

    func endActivity() {
        LiveActivitySyncState.clear()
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
