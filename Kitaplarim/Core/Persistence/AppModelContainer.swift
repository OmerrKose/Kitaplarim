//
//  AppModelContainer.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.10.2026.
//

import Foundation
import SwiftData

nonisolated public enum AppModelContainer {
    nonisolated public static let shared: ModelContainer = {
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
        ])
        // The iCloud entitlement exists only for iCloud Drive backups. Without `.none`, SwiftData would
        // turn on CloudKit mirroring automatically (and fail: unique/non-optional attributes).
        // Library sync goes through the Kitaplarım server instead.
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false, cloudKitDatabase: .none)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            let inMemoryConfig = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
            if let fallback = try? ModelContainer(for: schema, configurations: [inMemoryConfig]) {
                return fallback
            }
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()
}
