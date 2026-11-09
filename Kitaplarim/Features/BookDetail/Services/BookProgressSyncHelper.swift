//
//  BookProgressSyncHelper.swift
//  Kitaplarim
//
//  Consolidated progress side-effects helper for BookDetail views:
//  orchestrates widget synchronization, live activity page updates,
//  reading activity recording, and completion celebration scheduling.
//

import SwiftUI
import SwiftData

@MainActor
enum BookProgressSyncHelper {

    /// Records reading progress delta, synchronizes widget & live activity, and triggers completion celebration if finished.
    static func performProgressSync(
        book: Book,
        lastCommittedPage: inout Int?,
        wasNotRead: Bool,
        onComplete: (() -> Void)? = nil
    ) {
        let current = book.currentPage ?? 0
        let base = lastCommittedPage ?? current
        let delta = current - base
        lastCommittedPage = current
        if delta > 0 {
            ReadingActivityRecorder.record(pagesDelta: delta, minutes: 0)
        }

        clearAndMarkActiveRead(bookId: book.id)
        ReadingLiveActivityService.shared.syncCurrentPageIfMatching(bookId: book.id, currentPage: current)
        if book.status == .read && wasNotRead {
            scheduleCelebration(onComplete: onComplete)
        }
    }

    /// Marks the book as completed with animation, updates dates & pages, ends live activity, and triggers completion.
    static func finishBook(
        _ book: Book,
        totalPages: Int?,
        reduceMotion: Bool,
        onComplete: (() -> Void)? = nil
    ) {
        let wasNotRead = book.status != .read
        let total = totalPages ?? (book.currentPage ?? 0)
        let animation = reduceMotion ? Animation.easeInOut(duration: 0.15) : AppAnimation.statusChange
        withAnimation(animation) {
            book.status = .read
            book.updatedAt = Date()
            if total > 0 {
                book.currentPage = total
            }
            if book.finishedDate == nil {
                book.finishedDate = Date()
            }
        }
        clearAndMarkActiveRead(bookId: book.id)
        ReadingLiveActivityService.shared.endActivity()
        HapticManager.notification(.success)
        if wasNotRead {
            scheduleCelebration(onComplete: onComplete)
        }
    }

    /// Clears any pending page sync in the widget and marks the book as active reading.
    static func clearAndMarkActiveRead(bookId: UUID) {
        WidgetDataSyncService.shared.clearPendingPage(for: bookId)
        WidgetDataSyncService.shared.markBookAsActiveRead(bookId: bookId)
    }

    /// Schedules the completion celebration callback after a brief delay for animations to finish.
    static func scheduleCelebration(onComplete: (() -> Void)?) {
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(350))
            onComplete?()
        }
    }
}
