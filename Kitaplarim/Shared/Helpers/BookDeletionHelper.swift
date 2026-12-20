//
//  BookDeletionHelper.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI
import SwiftData

@MainActor
enum BookDeletionHelper {
    static func delete(book: Book, context: ModelContext) {
        HapticManager.notification(.warning)
        LibrarySyncService.shared.recordDeletion(bookId: book.id)
        withAnimation(AppAnimation.easeOut) {
            context.delete(book)
            try? context.save()
        }
        WidgetDataSyncService.shared.syncImmediately(context: context)
        Task {
            await LibrarySyncService.shared.sync(context: context)
        }
    }
}
