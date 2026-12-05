//
//  ReaderSpeechController.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 21.11.2026.
//

import AVFoundation
import MediaPlayer
import Observation
import UIKit

@Observable
final class ReaderSpeechController: NSObject {
    static let rateOptions: [Double] = [0.75, 1, 1.25, 1.5, 2]

    /// Speech has been started and not stopped (the controls show play/pause).
    private(set) var isActive = false
    private(set) var isPlaying = false
    /// Unit (page) currently being read.
    private(set) var currentUnit = 0
    /// Word being spoken, as a UTF-16 range in the current unit's text.
    private(set) var highlight: NSRange?
    /// Installed voice for the text's language is only the basic quality.
    private(set) var hasOnlyBasicVoice = false
    var rateMultiplier: Double = UserDefaults.standard.object(forKey: "readerSpeechRate") as? Double ?? 1 {
        didSet {
            UserDefaults.standard.set(rateMultiplier, forKey: "readerSpeechRate")
            // Queued utterances carry the old rate: re-queue now, or on resume when paused.
            if isPlaying {
                restart(at: chunkIndex)
            } else if isActive {
                stopSynthesizer()
            }
        }
    }

    /// Called when reading moves to another unit (PDF: turn the page).
    @ObservationIgnored var onUnitChange: ((Int) -> Void)?
    /// Called when a chunk starts, with its start offset; persist it to resume later.
    @ObservationIgnored var onProgress: ((_ unit: Int, _ offset: Int) -> Void)?

    @ObservationIgnored private let synthesizer = AVSpeechSynthesizer()
    @ObservationIgnored private var source: SpeechSource?
    @ObservationIgnored private var chunks: [SpeechChunk] = []
    @ObservationIgnored private var chunkIndex = 0
    /// Index of the next chunk to hand to the synthesizer.
    @ObservationIgnored private var nextToEnqueue = 0
    /// Bumped whenever queued speech is discarded, so late callbacks of cancelled utterances are ignored.
    @ObservationIgnored private var generation = 0
    @ObservationIgnored private var voice: AVSpeechSynthesisVoice?
    @ObservationIgnored private var activeLanguage: String?
    @ObservationIgnored private var voicesObserver: NSObjectProtocol?
    @ObservationIgnored var remoteCommandTokens: [(MPRemoteCommand, Any)] = []
    @ObservationIgnored var audioSessionObservers: [NSObjectProtocol] = []
    /// Last activate/deactivate request; the next one waits for it.
    @ObservationIgnored var audioSessionTask: Task<Void, Never>?

    /// Utterances queued ahead of the one being spoken, so sentences flow without gaps.
    private let lookahead = 2

    override init() {
        super.init()
        synthesizer.delegate = self
        refreshVoice(for: nil)
        voicesObserver = NotificationCenter.default.addObserver(
            forName: AVSpeechSynthesizer.availableVoicesDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.refreshVoice(for: self.activeLanguage)
            }
        }
    }

    deinit {
        if let voicesObserver {
            NotificationCenter.default.removeObserver(voicesObserver)
        }
    }

    private func refreshVoice(for language: String?) {
        let best = SpeechVoicePicker.bestVoice(for: language)
        voice = best
        hasOnlyBasicVoice = best?.quality == .default
    }

    // MARK: - Controls

    /// Starts reading `source` at `offset` inside `unit`, skipping units without speakable text; segmentation runs off main.
    /// Returns false when nothing from `unit` onward has text (e.g. a scanned, image-only PDF).
    /// A start superseded by `stop()` or another start returns true without speaking.
    func start(_ source: SpeechSource, unit: Int, offset: Int) async -> Bool {
        stopSynthesizer()
        self.source = source
        let startGeneration = generation
        let (language, segment) = await Task.detached(priority: .userInitiated) {
            (SpeechVoicePicker.detectLanguage(of: source.languageSample(from: unit)),
             source.firstSpeakableSegment(from: unit, offset: offset))
        }.value
        guard generation == startGeneration else { return true }
        guard let segment else {
            stop()
            return false
        }
        activeLanguage = language
        refreshVoice(for: language)
        apply(segment)
        isActive = true
        isPlaying = true
        installRemoteCommands()
        // Speak only once the playback session is active, so background audio works from the first sentence.
        let pendingGeneration = generation
        activateAudioSession { [weak self] in
            guard let self, self.isActive, self.isPlaying, self.generation == pendingGeneration else { return }
            self.restart(at: self.chunkIndex)
        }
        return true
    }

    func togglePlayPause() {
        isPlaying ? pause() : resume()
    }

    /// Pauses at the end of the current word.
    func pause() {
        guard isPlaying else { return }
        synthesizer.pauseSpeaking(at: .word)
        isPlaying = false
        updateNowPlaying()
    }

    /// Continues paused speech, or re-queues from the current sentence if the queue was dropped.
    func resume() {
        guard isActive, !isPlaying else { return }
        if synthesizer.isPaused {
            synthesizer.continueSpeaking()
            isPlaying = true
            updateNowPlaying()
        } else {
            restart(at: chunkIndex)
        }
    }

    /// Jumps `delta` sentences forward/backward, crossing into the next unit at the end.
    func skip(by delta: Int) {
        guard isActive else { return }
        let target = chunkIndex + delta
        if target >= chunks.count {
            advanceUnit()
        } else {
            restart(at: max(target, 0))
        }
    }

    /// Stops reading and releases the audio session, remote commands and owner callbacks.
    func stop() {
        stopSynthesizer()
        source = nil
        chunks = []
        isActive = false
        isPlaying = false
        highlight = nil
        removeRemoteCommands()
        deactivateAudioSession()
        // The owner's closures capture its view state, which owns this controller; release them.
        onUnitChange = nil
        onProgress = nil
    }

    /// Maps the user's rate multiplier to a clamped `AVSpeechUtterance` rate.
    static func utteranceRate(for multiplier: Double) -> Float {
        let rate = AVSpeechUtteranceDefaultSpeechRate + Float(multiplier - 1) * 0.2
        return min(max(rate, AVSpeechUtteranceMinimumSpeechRate), AVSpeechUtteranceMaximumSpeechRate)
    }

    // MARK: - Queueing

    /// Makes `segment` the current unit, turning the page when the unit changed.
    private func apply(_ segment: SpeechSource.Segment) {
        chunks = segment.chunks
        chunkIndex = segment.chunkIndex
        if segment.unit != currentUnit || !isActive {
            currentUnit = segment.unit
            onUnitChange?(segment.unit)
        }
    }

    /// Discards queued speech and starts speaking from chunk `index`.
    private func restart(at index: Int) {
        stopSynthesizer()
        chunkIndex = index
        nextToEnqueue = index
        isPlaying = true
        enqueueAhead()
        updateNowPlaying()
    }

    /// Queues utterances up to `lookahead` chunks past the one being spoken.
    private func enqueueAhead() {
        while nextToEnqueue < chunks.count, nextToEnqueue <= chunkIndex + lookahead {
            let utterance = ChunkUtterance(chunk: chunks[nextToEnqueue], index: nextToEnqueue, generation: generation)
            utterance.voice = voice
            utterance.rate = Self.utteranceRate(for: rateMultiplier)
            synthesizer.speak(utterance)
            nextToEnqueue += 1
        }
    }

    /// Moves to the next unit with text (segmented off main), or finishes at the end of the source.
    private func advanceUnit() {
        guard let source else { return }
        stopSynthesizer()
        let loadGeneration = generation
        let nextUnit = currentUnit + 1
        Task {
            let segment = await Task.detached(priority: .userInitiated) {
                source.firstSpeakableSegment(from: nextUnit, offset: 0)
            }.value
            // Stopped, restarted or skipped while segmenting.
            guard generation == loadGeneration else { return }
            guard let segment else {
                finish()
                return
            }
            apply(segment)
            // Paused meanwhile: `resume()` re-queues from the loaded chunk.
            if isPlaying { restart(at: chunkIndex) }
        }
    }

    /// Saves the end of the last chunk as progress, then stops.
    private func finish() {
        onProgress?(currentUnit, chunks.last.map { NSMaxRange($0.range) } ?? 0)
        stop()
    }

    /// Invalidates queued utterances and stops the synthesizer immediately.
    private func stopSynthesizer() {
        generation += 1
        if synthesizer.isSpeaking || synthesizer.isPaused {
            synthesizer.stopSpeaking(at: .immediate)
        }
    }

    /// Refreshes the lock-screen info for the current source.
    private func updateNowPlaying() {
        guard let source else { return }
        updateNowPlaying(title: source.title, artwork: source.artwork)
    }

    // MARK: - Synthesizer events (main actor)

    /// Marks chunk `index` as current and reports its start as progress.
    private func didStart(index: Int, generation: Int) {
        guard generation == self.generation, chunks.indices.contains(index) else { return }
        chunkIndex = index
        onProgress?(currentUnit, chunks[index].range.location)
    }

    /// Highlights the word being spoken, translated into the unit's text coordinates.
    /// Falls back to highlighting the full chunk when speech normalization changed string length.
    private func willSpeak(index: Int, generation: Int, range: NSRange, spokenLength: Int) {
        guard generation == self.generation, chunks.indices.contains(index) else { return }
        let chunkRange = chunks[index].range
        if spokenLength == chunkRange.length {
            highlight = NSRange(location: chunkRange.location + range.location, length: range.length)
        } else {
            highlight = chunkRange
        }
    }

    /// Queues the next chunk, or moves to the next unit after the last one.
    private func didFinish(index: Int, generation: Int) {
        guard generation == self.generation else { return }
        if index >= chunks.count - 1 {
            advanceUnit()
        } else {
            chunkIndex = index + 1
            enqueueAhead()
        }
    }
}

nonisolated final class ChunkUtterance: AVSpeechUtterance {
    // Delegate callbacks match these against the controller so cancelled utterances are ignored.
    let index: Int
    let generation: Int

    init(chunk: SpeechChunk, index: Int, generation: Int) {
        self.index = index
        self.generation = generation
        let spoken = SpeechSegmenter.normalizePDFText(chunk.text)
        super.init(string: spoken.isEmpty ? chunk.text : spoken)
    }

    required init?(coder: NSCoder) {
        nil
    }
}

extension ReaderSpeechController: AVSpeechSynthesizerDelegate {
    // The synthesizer may call back on a background queue; hop to main in submission order.
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        guard let utterance = utterance as? ChunkUtterance else { return }
        let (index, generation) = (utterance.index, utterance.generation)
        DispatchQueue.main.async { MainActor.assumeIsolated { self.didStart(index: index, generation: generation) } }
    }

    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        willSpeakRangeOfSpeechString characterRange: NSRange,
        utterance: AVSpeechUtterance
    ) {
        guard let utterance = utterance as? ChunkUtterance else { return }
        let (index, generation, spokenLength) = (utterance.index, utterance.generation, utterance.speechString.utf16.count)
        DispatchQueue.main.async {
            MainActor.assumeIsolated { self.willSpeak(index: index, generation: generation, range: characterRange, spokenLength: spokenLength) }
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        guard let utterance = utterance as? ChunkUtterance else { return }
        let (index, generation) = (utterance.index, utterance.generation)
        DispatchQueue.main.async { MainActor.assumeIsolated { self.didFinish(index: index, generation: generation) } }
    }
}
