//
//  SyncedSettings.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 23.12.2026.
//

import Foundation
import UIKit

/// Whitelist and Last-Write-Wins UserDefaults sync helper for account-level settings.
nonisolated public enum SyncedSettings {
    public static let exactKeys: [String] = [
        "dailyPageGoal",
        "profileName",
        "profileIconName",
        "profileIconColor",
        "profilePhotoUpdatedAt",
        "homeSectionOrderJson",
        "showHomeReadingHero",
        "showHomeGoalCard",
        "showHomeQuoteCard",
        "readerTextFontSize"
    ]

    private static let exactKeySet = Set(exactKeys)
    private static let timestampsKey = "kitaplarim_synced_settings_timestamps"

    public static func isAllowed(_ key: String) -> Bool {
        if exactKeySet.contains(key) { return true }
        guard key.hasPrefix("readingGoal_") else { return false }
        let suffix = String(key.dropFirst("readingGoal_".count))
        guard suffix.count == 4, let year = Int(suffix) else { return false }
        return (1900...2200).contains(year)
    }

    /// Collects all allowed setting keys currently present in `userDefaults` (including `readingGoal_YYYY`).
    public static func presentAllowedKeys(in userDefaults: UserDefaults = .standard) -> [String] {
        var keys = Set<String>()
        for key in exactKeys where userDefaults.object(forKey: key) != nil {
            keys.insert(key)
        }
        for key in userDefaults.dictionaryRepresentation().keys where key.hasPrefix("readingGoal_") && isAllowed(key) {
            keys.insert(key)
        }
        return keys.sorted()
    }

    public static func recordChange(key: String, at date: Date = Date(), userDefaults: UserDefaults = .standard) {
        guard isAllowed(key) else { return }
        var map = loadTimestamps(from: userDefaults)
        map[key] = date.timeIntervalSince1970
        saveTimestamps(map, to: userDefaults)
    }

    public static func buildDtos(
        since: Date?,
        now: Date = Date(),
        userDefaults: UserDefaults = .standard
    ) -> [SettingSyncDto] {
        var timestamps = loadTimestamps(from: userDefaults)
        var timestampsMutated = false
        var dtos: [SettingSyncDto] = []

        for key in presentAllowedKeys(in: userDefaults) {
            guard let raw = userDefaults.object(forKey: key),
                  let value = AnyCodableValue.fromUserDefaults(raw) else { continue }

            let updatedAt: Date
            if let saved = timestamps[key] {
                updatedAt = Date(timeIntervalSince1970: saved)
            } else {
                updatedAt = now
                timestamps[key] = now.timeIntervalSince1970
                timestampsMutated = true
            }

            if let since, updatedAt <= since {
                continue
            }

            dtos.append(SettingSyncDto(key: key, value: value, updatedAt: updatedAt))
        }

        if timestampsMutated {
            saveTimestamps(timestamps, to: userDefaults)
        }
        return dtos
    }

    @discardableResult
    public static func applyServerSettings(
        _ serverSettings: [SettingSyncDto],
        userDefaults: UserDefaults = .standard
    ) -> Int {
        guard !serverSettings.isEmpty else { return 0 }
        var timestamps = loadTimestamps(from: userDefaults)
        var applied = 0

        for item in serverSettings {
            guard isAllowed(item.key) else { continue }
            let localTs = timestamps[item.key].map { Date(timeIntervalSince1970: $0) }
            if let localTs, item.updatedAt <= localTs {
                continue
            }
            item.value.writeToUserDefaults(forKey: item.key, userDefaults: userDefaults)
            timestamps[item.key] = item.updatedAt.timeIntervalSince1970
            applied += 1
        }

        if applied > 0 {
            saveTimestamps(timestamps, to: userDefaults)
        }
        return applied
    }

    public static func clearTimestamps(userDefaults: UserDefaults = .standard) {
        userDefaults.removeObject(forKey: timestampsKey)
    }

    private static func loadTimestamps(from userDefaults: UserDefaults) -> [String: Double] {
        guard let data = userDefaults.data(forKey: timestampsKey),
              let map = try? JSONDecoder().decode([String: Double].self, from: data) else {
            return [:]
        }
        return map
    }

    private static func saveTimestamps(_ map: [String: Double], to userDefaults: UserDefaults) {
        if let data = try? JSONEncoder().encode(map) {
            userDefaults.set(data, forKey: timestampsKey)
        }
    }
}

/// Resizes cover/avatar image data to max 1200 px JPEG (0.8 quality, <= 1 MB) for blob sync.
nonisolated public enum SyncBlobHelper {
    public static let maxBlobBytes = 1_048_576

    public static func prepareJpeg(
        _ data: Data,
        maxDimension: CGFloat = 1200,
        quality: CGFloat = 0.8
    ) -> Data? {
        guard let image = UIImage(data: data) else { return nil }
        let size = image.size
        guard size.width > 0, size.height > 0 else { return nil }

        let maxSide = max(size.width, size.height)
        let targetSize: CGSize
        if maxSide > maxDimension {
            let scale = maxDimension / maxSide
            targetSize = CGSize(width: (size.width * scale).rounded(), height: (size.height * scale).rounded())
        } else {
            targetSize = size
        }

        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        format.opaque = true
        let rendered = UIGraphicsImageRenderer(size: targetSize, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: targetSize))
        }

        var currentQuality = quality
        while currentQuality >= 0.3 {
            if let jpeg = rendered.jpegData(compressionQuality: currentQuality),
               jpeg.count <= maxBlobBytes {
                return jpeg
            }
            currentQuality -= 0.15
        }
        return rendered.jpegData(compressionQuality: 0.25)
    }
}
