//
//  SpeechVoicePicker.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 21.11.2026.
//

import AVFoundation
import NaturalLanguage

nonisolated enum SpeechVoicePicker {
    static let fallbackLanguage = "tr-TR"

    /// BCP-47 language of the text ("tr", "en", …), detected from its beginning.
    static func detectLanguage(of sample: String) -> String? {
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(String(sample.prefix(2000)))
        return recognizer.dominantLanguage?.rawValue
    }

    /// Highest-quality installed voice for `language`, preferring its main region (tr-TR for Turkish).
    /// Novelty and personal voices are skipped.
    static func bestVoice(for language: String?) -> AVSpeechSynthesisVoice? {
        let code = language ?? String(fallbackLanguage.prefix(2))
        let candidates = AVSpeechSynthesisVoice.speechVoices().filter { voice in
            voice.language.hasPrefix(code)
                && !voice.voiceTraits.contains(.isNoveltyVoice)
                && !voice.voiceTraits.contains(.isPersonalVoice)
        }
        let preferredRegion = AVSpeechSynthesisVoice(language: code)?.language
        let best = candidates.max { lhs, rhs in
            if lhs.quality != rhs.quality { return lhs.quality.rawValue < rhs.quality.rawValue }
            return (lhs.language == preferredRegion ? 1 : 0) < (rhs.language == preferredRegion ? 1 : 0)
        }
        return best ?? AVSpeechSynthesisVoice(language: fallbackLanguage)
    }
}
