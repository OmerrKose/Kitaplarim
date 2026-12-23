//
//  SyncedSettings.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 23.12.2026.
//

import Foundation
import UIKit

/// Whitelist and fingerprint-tracked Last-Write-Wins UserDefaults sync helper for account-level settings.
nonisolated public enum SyncedSettings {
    private struct TrackedSetting: Codable {
        let fingerprint: String
        let updatedAt: Double
    }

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
    private static let trackedKey = "kitaplarim_synced_settings_tracked_v2"
    private static let legacyTimestampsKey = "kitaplarim_synced_settings_timestamps"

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

    /// Detects any local setting change via canonical value fingerprint and returns DTOs modified since `since`.
    public static func buildDtos(
        since: Date?,
        now: Date = Date(),
        userDefaults: UserDefaults = .standard
    ) -> [SettingSyncDto] {
        var tracked = loadTracked(from: userDefaults)
        var mutated = false
        var dtos: [SettingSyncDto] = []

        for key in presentAllowedKeys(in: userDefaults) {
            guard let raw = userDefaults.object(forKey: key),
                  let value = AnyCodableValue.fromUserDefaults(raw),
                  let fp = fingerprint(for: value) else { continue }

            let updatedAt: Date
            if let existing = tracked[key], existing.fingerprint == fp {
                updatedAt = Date(timeIntervalSince1970: existing.updatedAt)
            } else {
                updatedAt = now
                tracked[key] = TrackedSetting(fingerprint: fp, updatedAt: now.timeIntervalSince1970)
                mutated = true
            }

            if let since, updatedAt <= since {
                continue
            }

            dtos.append(SettingSyncDto(key: key, value: value, updatedAt: updatedAt))
        }

        if mutated {
            saveTracked(tracked, to: userDefaults)
        }
        return dtos
    }

    /// Applies newer server settings into `userDefaults` and updates their fingerprints so they do not echo back.
    @discardableResult
    public static func applyServerSettings(
        _ serverSettings: [SettingSyncDto],
        userDefaults: UserDefaults = .standard
    ) -> Int {
        guard !serverSettings.isEmpty else { return 0 }
        var tracked = loadTracked(from: userDefaults)
        var applied = 0

        for item in serverSettings {
            guard isAllowed(item.key) else { continue }
            if let existing = tracked[item.key],
               item.updatedAt <= Date(timeIntervalSince1970: existing.updatedAt) {
                continue
            }
            item.value.writeToUserDefaults(forKey: item.key, userDefaults: userDefaults)
            if let fp = fingerprint(for: item.value) {
                tracked[item.key] = TrackedSetting(fingerprint: fp, updatedAt: item.updatedAt.timeIntervalSince1970)
            }
            applied += 1
        }

        if applied > 0 {
            saveTracked(tracked, to: userDefaults)
        }
        return applied
    }

    public static func clearTimestamps(userDefaults: UserDefaults = .standard) {
        userDefaults.removeObject(forKey: trackedKey)
        userDefaults.removeObject(forKey: legacyTimestampsKey)
    }

    private static func fingerprint(for value: AnyCodableValue) -> String? {
        guard let data = try? JSONEncoder().encode(value) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    private static func loadTracked(from userDefaults: UserDefaults) -> [String: TrackedSetting] {
        guard let data = userDefaults.data(forKey: trackedKey),
              let map = try? JSONDecoder().decode([String: TrackedSetting].self, from: data) else {
            return [:]
        }
        return map
    }

    private static func saveTracked(_ map: [String: TrackedSetting], to userDefaults: UserDefaults) {
        if let data = try? JSONEncoder().encode(map) {
            userDefaults.set(data, forKey: trackedKey)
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
