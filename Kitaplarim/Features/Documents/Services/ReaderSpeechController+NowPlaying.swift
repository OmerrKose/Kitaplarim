//
//  ReaderSpeechController+NowPlaying.swift
//  Kitaplarim
//
//  Audio session, lock-screen / Control Center info and remote commands, so reading aloud keeps
//  going with the screen locked and can be controlled from there.
//

import AVFoundation
import MediaPlayer
import UIKit

extension ReaderSpeechController {
    /// `setActive` can block for a noticeable time while audio routes switch, so it runs on a serial
    /// background queue (serial keeps activate/deactivate in order). The async activate API would
    /// need iOS 27. `completion` runs on the main actor once the session is ready.
    nonisolated private static let audioSessionQueue = DispatchQueue(label: "com.omerkose.Kitaplarim.audioSession")

    func activateAudioSession(then completion: @escaping @MainActor () -> Void) {
        Self.audioSessionQueue.async {
            let session = AVAudioSession.sharedInstance()
            try? session.setCategory(.playback, mode: .spokenAudio)
            try? session.setActive(true)
            DispatchQueue.main.async { MainActor.assumeIsolated { completion() } }
        }

        let session = AVAudioSession.sharedInstance()

        guard interruptionObserver == nil else { return }
        interruptionObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: session,
            queue: .main
        ) { [weak self] notification in
            let info = notification.userInfo
            let type = (info?[AVAudioSessionInterruptionTypeKey] as? UInt).flatMap(AVAudioSession.InterruptionType.init)
            let options = AVAudioSession.InterruptionOptions(rawValue: info?[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0)
            MainActor.assumeIsolated {
                switch type {
                case .began:
                    self?.pause()
                case .ended where options.contains(.shouldResume):
                    self?.resume()
                default:
                    break
                }
            }
        }
    }

    func deactivateAudioSession() {
        if let interruptionObserver {
            NotificationCenter.default.removeObserver(interruptionObserver)
            self.interruptionObserver = nil
        }
        Self.audioSessionQueue.async {
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
    }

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

    func removeRemoteCommands() {
        for (command, token) in remoteCommandTokens {
            command.removeTarget(token)
        }
        remoteCommandTokens.removeAll()
    }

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
