//
//  ReaderSpeechControlsBar.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 21.11.2026.
//

import SwiftUI

struct ReaderSpeechControlsBar: View {
    @Bindable var speech: ReaderSpeechController
    var onClose: () -> Void

    var body: some View {
        HStack(spacing: AppSpacing.lg) {
            Menu {
                Picker("Hız", selection: $speech.rateMultiplier) {
                    ForEach(ReaderSpeechController.rateOptions, id: \.self) { rate in
                        Text(Self.rateLabel(rate)).tag(rate)
                    }
                }
            } label: {
                Text(Self.rateLabel(speech.rateMultiplier))
                    .font(AppTypography.captionBold)
                    .monospacedDigit()
                    .frame(minWidth: 40)
            }
            .accessibilityLabel("Okuma hızı")

            Button { speech.skip(by: -1) } label: {
                Image(systemName: "backward.fill")
            }
            .accessibilityLabel("Önceki cümle")

            Button { speech.togglePlayPause() } label: {
                Image(systemName: speech.isPlaying ? "pause.fill" : "play.fill")
                    .font(.system(size: 26))
                    .frame(width: 36)
            }
            .accessibilityLabel(speech.isPlaying ? "Duraklat" : "Devam et")

            Button { speech.skip(by: 1) } label: {
                Image(systemName: "forward.fill")
            }
            .accessibilityLabel("Sonraki cümle")

            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .semibold))
            }
            .accessibilityLabel("Sesli okumayı kapat")
        }
        .font(.system(size: 20))
        .foregroundStyle(AppColors.primary)
        .padding(.horizontal, AppSpacing.lg)
        .padding(.vertical, AppSpacing.md)
        .glassEffect(.regular, in: .capsule)
    }

    /// Formats a rate multiplier for display, e.g. "1,25×".
    static func rateLabel(_ rate: Double) -> String {
        rate.formatted(.number.precision(.fractionLength(0...2)).locale(Locale(identifier: "tr_TR"))) + "×"
    }
}
