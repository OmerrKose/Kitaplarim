//
//  WidgetSharedKeys.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.08.2026.
//

import Foundation

public enum WidgetSharedKeys {
    public static let appGroupIdentifier = "group.com.omerkose.Kitaplarim"
    public static let payloadStorageKey = "kitaplarim_widget_payload"
    public static let lastReadBookIdKey = "kitaplarim_last_read_book_id"
    public static let pendingWidgetPagesKey = "kitaplarim_pending_widget_pages"
    public static let liveActivityStateStorageKey = "kitaplarim_live_activity_state"

    public static let widgetPageUpdatedDarwinNotification = "com.omerkose.Kitaplarim.widgetPageUpdated"
    public static let liveActivityUpdatedDarwinNotification = "com.omerkose.Kitaplarim.liveActivityUpdated"
    public static let widgetPageUpdatedNotification = Notification.Name("kitaplarim.widgetPageUpdated")

    public static let coversDirectoryName = "WidgetCovers"

    public static var sharedUserDefaults: UserDefaults {
        UserDefaults(suiteName: appGroupIdentifier) ?? .standard
    }

    public static var sharedContainerURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier)
    }

    public static var coversDirectoryURL: URL? {
        guard let container = sharedContainerURL else { return nil }
        let dir = container.appendingPathComponent(coversDirectoryName, isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    public static func coverFileURL(for filename: String) -> URL? {
        coversDirectoryURL?.appendingPathComponent(filename)
    }

    public static func coverFilename(for bookId: UUID) -> String {
        "cover_\(bookId.uuidString).jpg"
    }
}
