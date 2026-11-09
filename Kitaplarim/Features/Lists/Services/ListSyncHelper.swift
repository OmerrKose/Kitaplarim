//
//  ListSyncHelper.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import Foundation
import SwiftData

@MainActor
enum ListSyncHelper {
    /// Saves the ModelContext, syncs widget data, and triggers asynchronous backend synchronization.
    static func saveAndSync(context: ModelContext, logMessage: String = "Failed to save ModelContext for list") {
        do {
            try context.save()
        } catch {
            AppLog.persistence.error("\(logMessage): \(error.localizedDescription)")
        }

        // Widget sync
        WidgetDataSyncService.shared.sync(context: context)

        // Backend backup/sync
        Task {
            await LibrarySyncService.shared.sync(context: context)
        }
    }
}
