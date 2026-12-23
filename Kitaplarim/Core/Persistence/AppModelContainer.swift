//
//  AppModelContainer.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.10.2026.
//

import Foundation
import os
import SwiftData

nonisolated public enum AppModelContainer {
    /// Result of opening the persistent SwiftData store. Never silently falls back to an in-memory store.
    nonisolated public static let loadResult: Result<ModelContainer, Error> = {
        let fileManager = FileManager.default
        if let appSupportURL = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first {
            if !fileManager.fileExists(atPath: appSupportURL.path) {
                try? fileManager.createDirectory(at: appSupportURL, withIntermediateDirectories: true, attributes: nil)
            }
        }

        let schema = Schema([
            Book.self,
            LibraryList.self,
            ReadingSession.self,
            DailyReadingLog.self,
            ReaderDocument.self,
            BadgeUnlock.self,
        ])
        // CloudKit mirroring stays off; library sync goes through the Kitaplarım server.
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false, cloudKitDatabase: .none)

        do {
            let container = try ModelContainer(for: schema, configurations: [modelConfiguration])
            return .success(container)
        } catch {
            AppLog.persistence.fault("Persistent ModelContainer failed to open: \(error.localizedDescription, privacy: .public)")
            return .failure(error)
        }
    }()

    nonisolated public static var shared: ModelContainer {
        switch loadResult {
        case .success(let container):
            return container
        case .failure(let error):
            fatalError("Persistent ModelContainer is unavailable: \(error)")
        }
    }
}
