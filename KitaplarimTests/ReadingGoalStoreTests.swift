//
//  ReadingGoalStoreTests.swift
//  KitaplarimTests
//
//  Created by Ömer Köse on 09.11.2026.
//

import XCTest
@testable import Kitaplarim

final class ReadingGoalStoreTests: XCTestCase {
    private var defaults: UserDefaults!
    private let suiteName = "ReadingGoalStoreTests"

    override func setUp() {
        super.setUp()
        defaults = UserDefaults(suiteName: suiteName)
        defaults.removePersistentDomain(forName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        super.tearDown()
    }

    func test_goal_unsetYear_returnsDefault() {
        XCTAssertEqual(ReadingGoalStore.goal(for: 2026, in: defaults), ReadingGoalStore.defaultGoal)
    }

    func test_migration_movesLegacyGoalsToCanonicalKeyAndRemovesLegacyKeys() {
        defaults.set(30, forKey: "yearlyReadingGoal_2025") // statistics screen (old)
        defaults.set(25, forKey: "readingGoal2026")         // home card (old)

        ReadingGoalStore.migrateLegacyKeys(in: defaults)

        XCTAssertEqual(ReadingGoalStore.goal(for: 2025, in: defaults), 30)
        XCTAssertEqual(ReadingGoalStore.goal(for: 2026, in: defaults), 25)
        XCTAssertNil(defaults.object(forKey: "yearlyReadingGoal_2025"))
        XCTAssertNil(defaults.object(forKey: "readingGoal2026"))
    }

    func test_migration_keepsExistingCanonicalGoal() {
        ReadingGoalStore.setGoal(40, for: 2026, in: defaults)
        defaults.set(25, forKey: "readingGoal2026")

        ReadingGoalStore.migrateLegacyKeys(in: defaults)

        XCTAssertEqual(ReadingGoalStore.goal(for: 2026, in: defaults), 40)
        XCTAssertNil(defaults.object(forKey: "readingGoal2026"))
    }
}
