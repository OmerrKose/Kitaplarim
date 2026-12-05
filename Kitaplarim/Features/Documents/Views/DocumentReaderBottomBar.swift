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
            if speech.hasOnlyBasicVoice, !voiceTipDismissed {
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
                .padding(.top, 2)
            Text("Sesli okuma şu an cihazın varsayılan sesini kullanıyor. Daha doğal bir ses için Ayarlar › Erişilebilirlik › Sesli İçerik › Sesler › Türkçe bölümünden \"Ses 1\" ya da \"Ses 2\"yi indirebilirsin.")
                .font(AppTypography.caption)
                .foregroundStyle(AppColors.textSecondary)
            Button {
                voiceTipDismissed = true
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(AppColors.textTertiary)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("İpucunu kapat")
        }
        .padding(.leading, AppSpacing.md)
        .padding(.trailing, AppSpacing.xs)
        .padding(.vertical, AppSpacing.sm)
        .glassEffect(.regular, in: .rect(cornerRadius: AppRadius.card))
    }
}
