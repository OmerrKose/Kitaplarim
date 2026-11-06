//
//  ServerHealthStateMachine.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 06.11.2026.
//

import Foundation

/// Pure state machine enforcing flapping protection:
/// - Shows the banner only after 2 consecutive failed health checks, OR 1 failure + no success within 5 seconds.
/// - Hides the banner immediately on any successful health check.
public struct ServerHealthStateMachine: Equatable, Sendable {
    public private(set) var consecutiveFailures: Int = 0
    public private(set) var firstFailureDate: Date? = nil
    public private(set) var isBannerVisible: Bool = false
    public let flappingThresholdSeconds: TimeInterval

    public init(flappingThresholdSeconds: TimeInterval = 5.0) {
        self.flappingThresholdSeconds = flappingThresholdSeconds
    }

    public mutating func recordSuccess() {
        consecutiveFailures = 0
        firstFailureDate = nil
        isBannerVisible = false
    }

    public mutating func recordFailure(at date: Date = Date()) {
        consecutiveFailures += 1
        if firstFailureDate == nil {
            firstFailureDate = date
        }
        evaluateBannerVisibility(now: date)
    }

    public mutating func evaluateTimer(now: Date = Date()) {
        evaluateBannerVisibility(now: now)
    }

    public mutating func reset() {
        consecutiveFailures = 0
        firstFailureDate = nil
        isBannerVisible = false
    }

    private mutating func evaluateBannerVisibility(now: Date) {
        if consecutiveFailures >= 2 {
            isBannerVisible = true
        } else if consecutiveFailures == 1, let first = firstFailureDate, now.timeIntervalSince(first) >= flappingThresholdSeconds {
            isBannerVisible = true
        }
    }
}
