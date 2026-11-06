//
//  ReadingSessionEngine.swift
//  Kitaplarim
//

import SwiftUI
import SwiftData

enum SessionFinishResult {
    case dismissedAccidental
    case completed
    case showSummary
}

@Observable
final class ReadingSessionEngine {
    var elapsedTime: TimeInterval = 0
    var timerActive: Bool = true

    // Wall-clock tracking state
    var sessionStartDate: Date = Date()
    var accumulatedPausedDuration: TimeInterval = 0
    var lastPauseDate: Date? = nil
    var lastObservedLiveActivityUpdate: Date = .distantPast
    var initialPage: Int = 0
    var initialStatus: ReadingStatus = .reading

    func startSession(for book: Book, startPage: Int, modelContext: ModelContext) {
        sessionStartDate = Date()
        accumulatedPausedDuration = 0
        lastPauseDate = nil
        lastObservedLiveActivityUpdate = Date()
        initialPage = startPage
        initialStatus = book.status
        recalculateElapsedTime()

        if book.status != .reading {
            book.status = .reading
        }
        book.lastReadDate = Date()
        book.updatedAt = Date()
        WidgetDataSyncService.shared.markBookAsActiveRead(bookId: book.id)
        let descriptor = FetchDescriptor<Book>()
        let all = (try? modelContext.fetch(descriptor)) ?? [book]
        WidgetDataSyncService.shared.syncImmediately(books: all)
        if #available(iOS 16.1, *) {
            ReadingLiveActivityService.shared.startActivity(
                bookId: book.id,
                bookTitle: book.title,
                bookAuthor: book.authors.first ?? "",
                startPage: startPage,
                totalPages: book.pageCount ?? 0,
                sessionStartDate: sessionStartDate
            )
        }
    }

    func toggleTimer(endPage: Int) {
        withAnimation(.spring(response: 0.3)) {
            timerActive.toggle()
        }
        HapticManager.impact(.medium)

        if timerActive {
            if let pausedAt = lastPauseDate {
                accumulatedPausedDuration += Date().timeIntervalSince(pausedAt)
                lastPauseDate = nil
            }
            recalculateElapsedTime()
            lastObservedLiveActivityUpdate = Date()
            if #available(iOS 16.1, *) {
                ReadingLiveActivityService.shared.updateActivity(
                    isPaused: false,
                    currentElapsedSeconds: elapsedTime,
                    currentPage: endPage
                )
            }
        } else {
            lastPauseDate = Date()
            recalculateElapsedTime()
            lastObservedLiveActivityUpdate = Date()
            if #available(iOS 16.1, *) {
                ReadingLiveActivityService.shared.updateActivity(
                    isPaused: true,
                    currentElapsedSeconds: elapsedTime,
                    currentPage: endPage
                )
            }
        }
    }

    func recalculateElapsedTime() {
        if timerActive {
            let totalSeconds = Date().timeIntervalSince(sessionStartDate) - accumulatedPausedDuration
            elapsedTime = max(0, totalSeconds)
        }
    }

    func reconcileExternalLiveActivityState(for book: Book, endPage: inout Int, onEndRequested: () -> Void) {
        guard let state = LiveActivitySyncState.load(),
              state.bookIdString == book.id.uuidString,
              state.updatedAt > lastObservedLiveActivityUpdate else {
            return
        }
        lastObservedLiveActivityUpdate = state.updatedAt

        if state.currentPage > endPage {
            endPage = state.currentPage
        }

        if state.didRequestEnd {
            elapsedTime = max(elapsedTime, state.currentElapsedSeconds)
            LiveActivitySyncState.clear()
            onEndRequested()
            return
        }

        let shouldBeActive = !state.isPaused
        if shouldBeActive != timerActive {
            timerActive = shouldBeActive
            if shouldBeActive {
                if let pausedAt = lastPauseDate {
                    accumulatedPausedDuration += Date().timeIntervalSince(pausedAt)
                    lastPauseDate = nil
                }
            } else {
                lastPauseDate = state.updatedAt
                elapsedTime = state.currentElapsedSeconds
            }
        }
    }

    func updatePage(newPage: Int, for book: Book) {
        if newPage > (book.currentPage ?? 0) {
            WidgetDataSyncService.shared.clearPendingPage(for: book.id)
            book.setProgress(to: newPage)
        }
        if #available(iOS 16.1, *) {
            ReadingLiveActivityService.shared.updateActivity(
                isPaused: !timerActive,
                currentElapsedSeconds: elapsedTime,
                currentPage: newPage
            )
        }
    }

    func finishSession(book: Book, startPage: Int, endPage: Int, modelContext: ModelContext) -> SessionFinishResult {
        timerActive = false
        recalculateElapsedTime()
        if #available(iOS 16.1, *) {
            ReadingLiveActivityService.shared.endActivity()
        }

        // If elapsed time is under 10 seconds and no pages were added, assume accidental start
        if elapsedTime < 10 && endPage == startPage {
            return .dismissedAccidental
        }

        HapticManager.notification(.success)
        // Persist dedicated ReadingSession record if time was spent or pages were logged
        if elapsedTime >= 10 || endPage > startPage {
            let session = ReadingSession(
                durationSeconds: elapsedTime,
                startPage: startPage,
                endPage: endPage,
                book: book
            )
            modelContext.insert(session)
            ReadingActivityRecorder.record(
                pagesDelta: max(0, endPage - startPage),
                minutes: Int(elapsedTime / 60),
                context: modelContext
            )
        }

        if endPage != (book.currentPage ?? 0) {
            book.setProgress(to: endPage)
        } else {
            book.lastReadDate = Date()
        }
        try? modelContext.save()

        WidgetDataSyncService.shared.markBookAsActiveRead(bookId: book.id)
        let finishDescriptor = FetchDescriptor<Book>()
        let allBooksAfterFinish = (try? modelContext.fetch(finishDescriptor)) ?? [book]
        WidgetDataSyncService.shared.syncImmediately(books: allBooksAfterFinish)

        let total = book.pageCount ?? 0
        let isBookCompleted = total > 0 && endPage >= total

        if isBookCompleted {
            return .completed
        } else {
            return .showSummary
        }
    }

    func discardSession(book: Book, initialPage: Int? = nil, initialStatus: ReadingStatus? = nil, modelContext: ModelContext) {
        timerActive = false
        if #available(iOS 16.1, *) {
            ReadingLiveActivityService.shared.endActivity()
        }
        LiveActivitySyncState.clear()

        let restorePage = initialPage ?? self.initialPage
        let restoreStatus = initialStatus ?? self.initialStatus

        var didChange = false
        if (book.currentPage ?? 0) != restorePage {
            book.setProgress(to: restorePage)
            didChange = true
        }
        if book.status != restoreStatus {
            book.status = restoreStatus
            didChange = true
        }

        if didChange {
            try? modelContext.save()
            let descriptor = FetchDescriptor<Book>()
            let allBooks = (try? modelContext.fetch(descriptor)) ?? [book]
            WidgetDataSyncService.shared.syncImmediately(books: allBooks)
        }
    }

    func endActivityOnDisappear() {
        if #available(iOS 16.1, *) {
            ReadingLiveActivityService.shared.endActivity()
        }
        LiveActivitySyncState.clear()
    }

    func formatTimer(_ time: TimeInterval) -> String {
        let hours = Int(time) / 3600
        let minutes = (Int(time) % 3600) / 60
        let seconds = Int(time) % 60

        if hours > 0 {
            return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%02d:%02d", minutes, seconds)
        }
    }
}
