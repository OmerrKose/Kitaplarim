//
//  ServerHealthStateMachineTests.swift
//  KitaplarimTests
//
//  Created by Ömer Köse on 06.11.2026.
//

import XCTest
@testable import Kitaplarim

final class ServerHealthStateMachineTests: XCTestCase {

    func testInitialStateIsHealthy() {
        let sm = ServerHealthStateMachine(flappingThresholdSeconds: 5.0)
        XCTAssertEqual(sm.consecutiveFailures, 0)
        XCTAssertNil(sm.firstFailureDate)
        XCTAssertFalse(sm.isBannerVisible)
    }

    func testStrikeOneDoesNotShowBanner() {
        var sm = ServerHealthStateMachine(flappingThresholdSeconds: 5.0)
        let t0 = Date(timeIntervalSince1970: 1000)

        sm.recordFailure(at: t0)

        XCTAssertEqual(sm.consecutiveFailures, 1)
        XCTAssertEqual(sm.firstFailureDate, t0)
        XCTAssertFalse(sm.isBannerVisible, "Single failure must NOT show the banner (flapping protection)")
    }

    func testStrikeTwoShowsBannerImmediately() {
        var sm = ServerHealthStateMachine(flappingThresholdSeconds: 5.0)
        let t0 = Date(timeIntervalSince1970: 1000)
        let t1 = Date(timeIntervalSince1970: 1001)

        sm.recordFailure(at: t0)
        XCTAssertFalse(sm.isBannerVisible)

        sm.recordFailure(at: t1)
        XCTAssertEqual(sm.consecutiveFailures, 2)
        XCTAssertTrue(sm.isBannerVisible, "2 consecutive failures MUST show the banner immediately")
    }

    func testSingleFailureShowsBannerAfterFiveSeconds() {
        var sm = ServerHealthStateMachine(flappingThresholdSeconds: 5.0)
        let t0 = Date(timeIntervalSince1970: 1000)

        sm.recordFailure(at: t0)
        XCTAssertFalse(sm.isBannerVisible)

        // Evaluate at 4.9s: still within grace period
        sm.evaluateTimer(now: Date(timeIntervalSince1970: 1004.9))
        XCTAssertFalse(sm.isBannerVisible, "At 4.9s banner must remain hidden")

        // Evaluate at exactly 5.0s: grace period expired, no success arrived
        sm.evaluateTimer(now: Date(timeIntervalSince1970: 1005.0))
        XCTAssertTrue(sm.isBannerVisible, "After 5.0s of continuous failure, banner MUST be visible")
    }

    func testSuccessImmediatelyHidesBanner() {
        var sm = ServerHealthStateMachine(flappingThresholdSeconds: 5.0)
        let t0 = Date(timeIntervalSince1970: 1000)

        sm.recordFailure(at: t0)
        sm.recordFailure(at: t0.addingTimeInterval(1))
        XCTAssertTrue(sm.isBannerVisible)

        sm.recordSuccess()
        XCTAssertFalse(sm.isBannerVisible, "Success must immediately hide the banner")
        XCTAssertEqual(sm.consecutiveFailures, 0)
        XCTAssertNil(sm.firstFailureDate)
    }

    func testIntermittentFlappingDoesNotShowBanner() {
        var sm = ServerHealthStateMachine(flappingThresholdSeconds: 5.0)
        var currentTime = Date(timeIntervalSince1970: 1000)

        // Flapping pattern: fail, succeed, fail, succeed
        for _ in 0..<5 {
            sm.recordFailure(at: currentTime)
            XCTAssertFalse(sm.isBannerVisible, "Transient single failure must not trigger banner")

            currentTime = currentTime.addingTimeInterval(1.0)
            sm.recordSuccess()
            XCTAssertFalse(sm.isBannerVisible)
            XCTAssertEqual(sm.consecutiveFailures, 0)

            currentTime = currentTime.addingTimeInterval(1.0)
        }

        XCTAssertFalse(sm.isBannerVisible)
    }

    func testResetRestoresCleanState() {
        var sm = ServerHealthStateMachine(flappingThresholdSeconds: 5.0)
        let t0 = Date(timeIntervalSince1970: 1000)

        sm.recordFailure(at: t0)
        sm.recordFailure(at: t0.addingTimeInterval(1))
        XCTAssertTrue(sm.isBannerVisible)

        sm.reset()
        XCTAssertFalse(sm.isBannerVisible)
        XCTAssertEqual(sm.consecutiveFailures, 0)
        XCTAssertNil(sm.firstFailureDate)
    }

    func testCustomFlappingThreshold() {
        var sm = ServerHealthStateMachine(flappingThresholdSeconds: 10.0)
        let t0 = Date(timeIntervalSince1970: 1000)

        sm.recordFailure(at: t0)

        sm.evaluateTimer(now: Date(timeIntervalSince1970: 1006.0))
        XCTAssertFalse(sm.isBannerVisible, "At 6.0s with 10.0s threshold, banner must remain hidden")

        sm.evaluateTimer(now: Date(timeIntervalSince1970: 1010.0))
        XCTAssertTrue(sm.isBannerVisible, "At 10.0s with 10.0s threshold, banner must become visible")
    }
}
