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

        // Skip debounced widget and network side effects during unit tests
        guard ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil else { return }

        // Widget sync
        WidgetDataSyncService.shared.sync(context: context)

        // Backend backup/sync
        let container = context.container
        Task {
            await LibrarySyncService.shared.sync(context: ModelContext(container))
        }
    }
}
