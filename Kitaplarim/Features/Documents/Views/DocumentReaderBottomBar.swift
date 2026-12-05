//
//  DocumentReaderBottomBar.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 22.11.2026.
//

import SwiftUI

struct DocumentReaderBottomBar: View {
    let document: ReaderDocument
    let speech: ReaderSpeechController
    var onGoToPage: () -> Void

    @AppStorage("readerVoiceTipDismissed") private var voiceTipDismissed = false

    var body: some View {
        VStack(spacing: AppSpacing.sm) {
            if speech.isActive, speech.hasOnlyBasicVoice, !voiceTipDismissed {
                voiceTip
            }
            if speech.isActive {
                ReaderSpeechControlsBar(speech: speech) { speech.stop() }
            }
            progressBar
        }
        .padding(.horizontal, AppSpacing.screenHorizontal)
        .padding(.bottom, AppSpacing.xs)
    }

    private var progressBar: some View {
        HStack(spacing: AppSpacing.md) {
            ProgressView(value: document.progress)
                .tint(AppColors.primary)
            Text(DocumentFormatting.progressSummary(of: document))
                .font(AppTypography.captionBold)
                .monospacedDigit()
                .foregroundStyle(AppColors.textSecondary)
            if document.format == .pdf {
                Button(action: onGoToPage) {
                    Image(systemName: "arrow.right.doc.on.clipboard")
                }
                .accessibilityLabel("Sayfaya git")
            }
        }
        .padding(.horizontal, AppSpacing.md)
        .padding(.vertical, 10)
        .glassEffect(.regular, in: .capsule)
    }

    private var voiceTip: some View {
        HStack(alignment: .top, spacing: AppSpacing.sm) {
            Image(systemName: "waveform")
                .foregroundStyle(AppColors.primary)
            Text("Daha doğal bir ses için: Ayarlar › Erişilebilirlik › Sesli İçerik › Sesler › Türkçe bölümünden \"Gelişmiş\" bir ses indirebilirsin.")
                .font(AppTypography.caption)
                .foregroundStyle(AppColors.textSecondary)
            Button {
                voiceTipDismissed = true
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(AppColors.textTertiary)
            }
            .accessibilityLabel("İpucunu kapat")
        }
        .padding(AppSpacing.md)
        .glassEffect(.regular, in: .rect(cornerRadius: AppRadius.card))
    }
}
