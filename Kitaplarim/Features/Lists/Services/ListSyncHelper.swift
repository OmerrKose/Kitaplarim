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
    typealias SyncEffects = @MainActor (ModelContext) -> Void

    static let defaultSyncEffects: SyncEffects = { context in
        WidgetDataSyncService.shared.sync(context: context)
        let container = context.container
        Task {
            await LibrarySyncService.shared.sync(context: ModelContext(container))
        }
    }

    /// Saves the ModelContext and runs post-save sync/widget side effects.
    static func saveAndSync(
        context: ModelContext,
        logMessage: String = "Failed to save ModelContext for list",
        syncEffects: SyncEffects? = nil
    ) {
        do {
            try context.save()
        } catch {
            AppLog.persistence.error("\(logMessage): \(error.localizedDescription)")
        }

        (syncEffects ?? defaultSyncEffects)(context)
    }
}
