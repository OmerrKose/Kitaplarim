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
    public private(set) var isAppActive: Bool = true

    public private(set) var healthStateMachine = ServerHealthStateMachine(flappingThresholdSeconds: 5.0)
    private var gracePeriodTask: Task<Void, Never>?

    /// While a connection issue is shown, the server is re-checked at this fixed interval.
    private static let pollInterval: TimeInterval = 10.0

    private let monitor = NWPathMonitor()
    private let monitorQueue = DispatchQueue(label: "com.omerkose.kitaplarim.networkMonitor")
    private var pollingTask: Task<Void, Never>?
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

                self.stopPolling()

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
                        self.startPollingIfNeeded()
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
                startPollingIfNeeded()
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
                stopPolling()
            }
            return nil
        } else {
            healthStateMachine.recordFailure(at: now)
            self.isServerReachable = !healthStateMachine.isBannerVisible

            if !healthStateMachine.isBannerVisible && healthStateMachine.consecutiveFailures == 1 {
                scheduleGracePeriodTimer()
            }

            if !isFromPolling {
                startPollingIfNeeded()
            }
            return connectionIssue
        }
    }

    public func stopPolling() {
        pollingTask?.cancel()
        pollingTask = nil
    }

    public func handleSceneActive() {
        isAppActive = true
        stopPolling()
    }

    public func handleSceneBackground() {
        isAppActive = false
        stopPolling()
    }

    public func startPollingIfNeeded() {
        guard isAppActive else { return }
        guard connectionIssue != nil else { return }
        guard pollingTask == nil else { return }

        pollingTask = Task { [weak self] in
            while !Task.isCancelled {
                do {
                    try await Task.sleep(for: .seconds(Self.pollInterval))
                } catch {
                    return
                }

                guard let self, !Task.isCancelled, self.isAppActive else { return }

                let hadIssue = self.connectionIssue != nil
                let issue = await self.checkConnectivityAndServer(isFromPolling: true)
                guard !Task.isCancelled else { return }

                if issue == nil {
                    self.stopPolling()
                    if hadIssue {
                        NotificationCenter.default.post(name: LibrarySyncService.connectivityRestoredNotification, object: nil)
                    }
                    return
                }
            }
        }
    }

    @discardableResult
    public func manualRetry() async -> LibrarySyncService.ConnectionIssue? {
        stopPolling()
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
        startPollingIfNeeded()
    }

    public func markServerReachable() {
        gracePeriodTask?.cancel()
        gracePeriodTask = nil
        healthStateMachine.recordSuccess()
        self.isServerReachable = true
        stopPolling()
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
            startPollingIfNeeded()
        }
    }
}
