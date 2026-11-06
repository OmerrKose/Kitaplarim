//
//  ConnectivityMonitor.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.10.2026.
//

import Foundation
import Network
import Observation

@Observable
@MainActor
public final class ConnectivityMonitor {
    public static let shared = ConnectivityMonitor()

    public var isOnline: Bool = true
    public var isWiFiConnected: Bool = true
    public private(set) var isServerReachable: Bool = true
    public var isCheckingConnection: Bool = false
    public private(set) var currentRetryInterval: TimeInterval = 5.0
    public private(set) var isAppActive: Bool = true

    public private(set) var healthStateMachine = ServerHealthStateMachine(flappingThresholdSeconds: 5.0)
    private var gracePeriodTask: Task<Void, Never>?

    private static let baseRetryInterval: TimeInterval = 5.0
    private static let maxRetryInterval: TimeInterval = 60.0

    private let monitor = NWPathMonitor()
    private let monitorQueue = DispatchQueue(label: "com.omerkose.kitaplarim.networkMonitor")
    private var backoffTask: Task<Void, Never>?
    private let syncClient: SyncClient

    public var connectionIssue: LibrarySyncService.ConnectionIssue? {
        if !isOnline || !isWiFiConnected {
            return .wifiOff
        }
        if !isServerReachable {
            return .serverUnreachable
        }
        return nil
    }

    public init(syncClient: SyncClient? = nil) {
        self.syncClient = syncClient ?? SyncClient()
        startMonitoring()
    }

    private func startMonitoring() {
        monitor.pathUpdateHandler = { [weak self] path in
            Task { @MainActor [weak self] in
                guard let self else { return }
                let reachable = path.status == .satisfied
                #if targetEnvironment(simulator)
                let wifiOn = reachable
                #else
                let wifiOn = reachable && (path.usesInterfaceType(.wifi) || path.usesInterfaceType(.wiredEthernet) || path.usesInterfaceType(.cellular))
                #endif
                let hadIssue = self.connectionIssue != nil
                let becameOnline = (!self.isOnline || !self.isWiFiConnected) && reachable && wifiOn
                self.isOnline = reachable
                self.isWiFiConnected = wifiOn

                self.resetBackoff()
                self.stopBackoffPolling()

                if reachable && wifiOn {
                    // Re-check whenever we came back online OR an issue is still pending
                    if (becameOnline || hadIssue) && self.isAppActive {
                        let issue = await self.checkConnectivityAndServer()
                        if hadIssue && issue == nil {
                            NotificationCenter.default.post(name: LibrarySyncService.connectivityRestoredNotification, object: nil)
                        }
                    }
                } else {
                    if self.isAppActive {
                        self.startBackoffPollingIfNeeded()
                    }
                }
            }
        }
        monitor.start(queue: monitorQueue)
    }

    /// Actively checks 1) network interface status, and 2) backend /health endpoint
    @discardableResult
    public func checkConnectivityAndServer(isFromPolling: Bool = false) async -> LibrarySyncService.ConnectionIssue? {
        guard isOnline && isWiFiConnected else {
            if !isFromPolling {
                startBackoffPollingIfNeeded()
            }
            return .wifiOff
        }

        isCheckingConnection = true
        defer { isCheckingConnection = false }

        let reachable = await syncClient.checkHealth(timeout: 5.0)
        let now = Date()

        if reachable {
            gracePeriodTask?.cancel()
            gracePeriodTask = nil
            healthStateMachine.recordSuccess()
            self.isServerReachable = true

            if !isFromPolling {
                resetBackoff()
                stopBackoffPolling()
            }
            return nil
        } else {
            healthStateMachine.recordFailure(at: now)
            self.isServerReachable = !healthStateMachine.isBannerVisible

            if !healthStateMachine.isBannerVisible && healthStateMachine.consecutiveFailures == 1 {
                scheduleGracePeriodTimer()
            }

            if !isFromPolling {
                startBackoffPollingIfNeeded()
            }
            return connectionIssue
        }
    }

    public func resetBackoff() {
        currentRetryInterval = Self.baseRetryInterval
    }

    public func stopBackoffPolling() {
        backoffTask?.cancel()
        backoffTask = nil
    }

    public func handleSceneActive() {
        isAppActive = true
        resetBackoff()
        stopBackoffPolling()
    }

    public func handleSceneBackground() {
        isAppActive = false
        stopBackoffPolling()
    }

    public func startBackoffPollingIfNeeded() {
        guard isAppActive else { return }
        guard connectionIssue != nil else { return }
        guard backoffTask == nil else { return }

        backoffTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                let interval = self.currentRetryInterval
                do {
                    try await Task.sleep(for: .seconds(interval))
                } catch {
                    return
                }

                guard !Task.isCancelled else { return }
                guard self.isAppActive else { return }

                let hadIssue = self.connectionIssue != nil
                let issue = await self.checkConnectivityAndServer(isFromPolling: true)
                guard !Task.isCancelled else { return }

                if issue == nil {
                    self.resetBackoff()
                    self.stopBackoffPolling()
                    if hadIssue {
                        NotificationCenter.default.post(name: LibrarySyncService.connectivityRestoredNotification, object: nil)
                    }
                    return
                } else {
                    self.currentRetryInterval = min(self.currentRetryInterval * 2, Self.maxRetryInterval)
                }
            }
        }
    }

    @discardableResult
    public func manualRetry() async -> LibrarySyncService.ConnectionIssue? {
        resetBackoff()
        stopBackoffPolling()
        let hadIssue = connectionIssue != nil
        let issue = await checkConnectivityAndServer(isFromPolling: false)
        if hadIssue && issue == nil {
            NotificationCenter.default.post(name: LibrarySyncService.connectivityRestoredNotification, object: nil)
        }
        return issue
    }

    public func markServerUnreachable() {
        let now = Date()
        healthStateMachine.recordFailure(at: now)
        self.isServerReachable = !healthStateMachine.isBannerVisible
        if !healthStateMachine.isBannerVisible && healthStateMachine.consecutiveFailures == 1 {
            scheduleGracePeriodTimer()
        }
        startBackoffPollingIfNeeded()
    }

    public func markServerReachable() {
        gracePeriodTask?.cancel()
        gracePeriodTask = nil
        healthStateMachine.recordSuccess()
        self.isServerReachable = true
        resetBackoff()
        stopBackoffPolling()
    }

    private func scheduleGracePeriodTimer() {
        gracePeriodTask?.cancel()
        gracePeriodTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(5))
            guard !Task.isCancelled else { return }
            self?.handleGracePeriodExpired()
        }
    }

    private func handleGracePeriodExpired() {
        healthStateMachine.evaluateTimer(now: Date())
        self.isServerReachable = !healthStateMachine.isBannerVisible
        if connectionIssue != nil {
            startBackoffPollingIfNeeded()
        }
    }
}
