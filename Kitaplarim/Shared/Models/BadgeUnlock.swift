//
//  BadgeUnlock.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 23.12.2026.
//

import Foundation
import SwiftData

@Model
final class BadgeUnlock {
    @Attribute(.unique) var badgeId: String
    var unlockedAt: Date
    var updatedAt: Date

    init(badgeId: String, unlockedAt: Date, updatedAt: Date = Date()) {
        self.badgeId = badgeId
        self.unlockedAt = unlockedAt
        self.updatedAt = updatedAt
    }
}
