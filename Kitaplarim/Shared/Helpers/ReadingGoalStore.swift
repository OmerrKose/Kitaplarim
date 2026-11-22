//
//  ReadingGoalStore.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 09.11.2026.
//

import Foundation

nonisolated enum ReadingGoalStore {
    static let defaultGoal = 12

    /// Canonical UserDefaults key for a year's goal. Older builds used three different keys
    /// (home card, statistics, widget), so every reader/writer must go through this one.
    static func key(for year: Int) -> String { "readingGoal_\(year)" }

    static var currentYear: Int { Calendar.current.component(.year, from: Date()) }

    /// Stored goal for the year, or `defaultGoal` when unset.
    static func goal(for year: Int = currentYear, in defaults: UserDefaults = .standard) -> Int {
        let stored = defaults.integer(forKey: key(for: year))
        return stored > 0 ? stored : defaultGoal
    }

    static func setGoal(_ goal: Int, for year: Int = currentYear, in defaults: UserDefaults = .standard) {
        defaults.set(goal, forKey: key(for: year))
    }

    /// One-time move of goals from legacy keys (`yearlyReadingGoal_<year>`, `readingGoal<year>`)
    /// into the canonical key; an existing canonical value wins and legacy keys are removed.
    static func migrateLegacyKeys(in defaults: UserDefaults = .standard) {
        let legacyPrefixes = ["yearlyReadingGoal_", "readingGoal"]
        for storedKey in defaults.dictionaryRepresentation().keys {
            guard let prefix = legacyPrefixes.first(where: { storedKey.hasPrefix($0) }),
                  let year = Int(storedKey.dropFirst(prefix.count)),
                  storedKey != key(for: year) else { continue }
            let goal = defaults.integer(forKey: storedKey)
            if defaults.integer(forKey: key(for: year)) <= 0, goal > 0 {
                defaults.set(goal, forKey: key(for: year))
            }
            defaults.removeObject(forKey: storedKey)
        }
    }
}
