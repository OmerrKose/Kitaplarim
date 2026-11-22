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

struct SpeechSource {
    let title: String
    /// One unit for plain text, one unit per page for PDF.
    let unitCount: Int
    let artwork: UIImage?
    /// Returns the text of the given unit.
    let text: (Int) -> String
}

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
    @ObservationIgnored var remoteCommandTokens: [(MPRemoteCommand, Any)] = []
    @ObservationIgnored var audioSessionObservers: [NSObjectProtocol] = []
    /// Last activate/deactivate request; the next one waits for it.
    @ObservationIgnored var audioSessionTask: Task<Void, Never>?

    /// Utterances queued ahead of the one being spoken, so sentences flow without gaps.
    private let lookahead = 2

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    // MARK: - Controls

    /// Starts reading `source` at `offset` inside `unit`, skipping units without speakable text.
    /// Returns false when nothing from `unit` onward has text (e.g. a scanned, image-only PDF).
    func start(_ source: SpeechSource, unit: Int, offset: Int) -> Bool {
        stopSynthesizer()
        self.source = source
        let sample = (unit..<min(unit + 3, source.unitCount)).map(source.text).joined(separator: " ")
        voice = SpeechVoicePicker.bestVoice(for: SpeechVoicePicker.detectLanguage(of: sample))
        hasOnlyBasicVoice = voice?.quality == .default

        guard load(unit: unit, offset: offset) else {
            stop()
            return false
        }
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

    /// Segments `unit`, moving forward to the next unit that has speakable text. Returns false at the end.
    private func load(unit: Int, offset: Int) -> Bool {
        guard let source else { return false }
        var candidate = unit
        var startOffset = offset
        while candidate < source.unitCount {
            let unitChunks = SpeechSegmenter.chunks(in: source.text(candidate))
            if !unitChunks.isEmpty {
                chunks = unitChunks
                chunkIndex = SpeechSegmenter.chunkIndex(containing: startOffset, in: unitChunks)
                if candidate != currentUnit || !isActive {
                    currentUnit = candidate
                    onUnitChange?(candidate)
                }
                return true
            }
            candidate += 1
            startOffset = 0
        }
        return false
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

    /// Moves to the next unit with text, or finishes at the end of the source.
    private func advanceUnit() {
        guard load(unit: currentUnit + 1, offset: 0) else {
            finish()
            return
        }
        restart(at: chunkIndex)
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
    private func willSpeak(index: Int, generation: Int, range: NSRange) {
        guard generation == self.generation, chunks.indices.contains(index) else { return }
        highlight = NSRange(location: chunks[index].range.location + range.location, length: range.length)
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
        super.init(string: chunk.text)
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
        let (index, generation) = (utterance.index, utterance.generation)
        DispatchQueue.main.async {
            MainActor.assumeIsolated { self.willSpeak(index: index, generation: generation, range: characterRange) }
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        guard let utterance = utterance as? ChunkUtterance else { return }
        let (index, generation) = (utterance.index, utterance.generation)
        DispatchQueue.main.async { MainActor.assumeIsolated { self.didFinish(index: index, generation: generation) } }
    }
}
