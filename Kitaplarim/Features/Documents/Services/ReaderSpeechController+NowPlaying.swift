//
//  ReaderSpeechController+NowPlaying.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 21.11.2026.
//

import AVFoundation
import MediaPlayer
import UIKit

extension ReaderSpeechController {
    /// Configures category and activates the playback session off the main thread
    /// (`@concurrent` avoids main-actor hopping under Approachable Concurrency).
    @concurrent nonisolated private static func configureAndActivateAudioSession() async {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .spokenAudio)
        _ = try? await session.activate(options: [])
    }

    @concurrent nonisolated private static func deactivateSharedAudioSession() async {
        _ = try? await AVAudioSession.sharedInstance().deactivate(options: .notifyOthersOnDeactivation)
    }

    /// Activates the playback session without blocking the main thread and calls `completion` once it is ready.
    func activateAudioSession(then completion: @escaping @MainActor () -> Void) {
        let session = AVAudioSession.sharedInstance()
        // Chained after the previous activate/deactivate so a quick stop/start can't finish out of order.
        audioSessionTask = Task { [previous = audioSessionTask] in
            await previous?.value
            await Self.configureAndActivateAudioSession()
            completion()
        }
        observeAudioSession(session)
    }

    /// Deactivates the session (letting interrupted apps resume) and clears the lock-screen info.
    func deactivateAudioSession() {
        audioSessionObservers.forEach(NotificationCenter.default.removeObserver)
        audioSessionObservers.removeAll()
        audioSessionTask = Task { [previous = audioSessionTask] in
            await previous?.value
            await Self.deactivateSharedAudioSession()
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
    }

    /// Pauses when the system takes the audio away (call, alarm) and resumes when it recommends so.
    private func observeAudioSession(_ session: AVAudioSession) {
        guard audioSessionObservers.isEmpty else { return }
        let center = NotificationCenter.default
        audioSessionObservers = [
            center.addObserver(forName: AVAudioSession.didBecomeInactiveNotification, object: session, queue: .main) { [weak self] notification in
                let context = notification.userInfo?[AVAudioSession.deactivationContextKey] as? AVAudioSession.DeactivationContext
                // Our own deactivation (source .app) is not an interruption.
                guard context?.source == .system else { return }
                MainActor.assumeIsolated { self?.pause() }
            },
            center.addObserver(forName: AVAudioSession.resumptionRecommendationNotification, object: session, queue: .main) { [weak self] notification in
                let context = notification.userInfo?[AVAudioSession.resumptionContextKey] as? AVAudioSession.ResumptionContext
                guard context?.recommendation == .shouldResume else { return }
                MainActor.assumeIsolated { self?.resume() }
            },
        ]
    }

    /// Wires lock-screen / Control Center buttons to playback controls.
    func installRemoteCommands() {
        guard remoteCommandTokens.isEmpty else { return }
        let center = MPRemoteCommandCenter.shared()
        let handlers: [(MPRemoteCommand, @MainActor () -> Void)] = [
            (center.playCommand, { [weak self] in self?.resume() }),
            (center.pauseCommand, { [weak self] in self?.pause() }),
            (center.togglePlayPauseCommand, { [weak self] in self?.togglePlayPause() }),
            (center.nextTrackCommand, { [weak self] in self?.skip(by: 1) }),
            (center.previousTrackCommand, { [weak self] in self?.skip(by: -1) }),
        ]
        for (command, action) in handlers {
            command.isEnabled = true
            // Explicitly @Sendable: otherwise the closure is inferred main-actor isolated and would
            // trap if MediaPlayer ever invoked it off the main thread.
            let token = command.addTarget { @Sendable _ in
                DispatchQueue.main.async { MainActor.assumeIsolated { action() } }
                return .success
            }
            remoteCommandTokens.append((command, token))
        }
    }

    /// Detaches the lock-screen buttons installed by `installRemoteCommands`.
    func removeRemoteCommands() {
        for (command, token) in remoteCommandTokens {
            command.removeTarget(token)
        }
        remoteCommandTokens.removeAll()
    }

    /// Publishes title, artwork and play state to the lock screen / Control Center.
    func updateNowPlaying(title: String, artwork: UIImage?) {
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: title,
            MPMediaItemPropertyArtist: "Kitaplarım",
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0,
        ]
        if let artwork {
            info[MPMediaItemPropertyArtwork] = Self.mediaArtwork(artwork)
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }

    /// Built outside the main actor: MediaPlayer calls the request handler on a background queue.
    nonisolated private static func mediaArtwork(_ image: UIImage) -> MPMediaItemArtwork {
        MPMediaItemArtwork(boundsSize: image.size) { _ in image }
    }
}
