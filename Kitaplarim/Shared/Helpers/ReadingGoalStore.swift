//
//  ReadingGoalStore.swift
//  Kitaplarim
//
//  Single source of truth for the yearly book goal. Older builds stored the goal under
//  three different keys (home card, statistics screen, widget), so a goal set in one place
//  could show differently elsewhere. Everything now reads/writes `readingGoal_<year>`.
//

import Foundation

nonisolated enum ReadingGoalStore {
    static let defaultGoal = 12

    static func key(for year: Int) -> String { "readingGoal_\(year)" }

    static var currentYear: Int { Calendar.current.component(.year, from: Date()) }

    static func goal(for year: Int = currentYear, in defaults: UserDefaults = .standard) -> Int {
        let stored = defaults.integer(forKey: key(for: year))
        return stored > 0 ? stored : defaultGoal
    }

    static func setGoal(_ goal: Int, for year: Int = currentYear, in defaults: UserDefaults = .standard) {
        defaults.set(goal, forKey: key(for: year))
    }

    /// One-time move of goals saved under the legacy keys (`yearlyReadingGoal_<year>` from the
    /// statistics screen, `readingGoal<year>` from the home card) into the canonical key.
    /// A canonical value always wins; legacy keys are removed afterwards.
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
