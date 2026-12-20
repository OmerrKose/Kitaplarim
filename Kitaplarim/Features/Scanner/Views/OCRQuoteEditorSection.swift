//
//  OCRQuoteEditorSection.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 09.11.2026.
//

import SwiftUI

struct OCRQuoteEditorSection: View {
    @Binding var quoteText: String
    @Binding var pageInput: String
    @Binding var noteInput: String
    let isProcessing: Bool

    var body: some View {
        VStack(spacing: AppSpacing.lg) {
            // MARK: - Extracted Quote Text Box
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label("Alıntı Metni", systemImage: "quote.opening")
                        .font(.headline)
                    Spacer()
                    if !quoteText.isEmpty {
                        Text("\(quoteText.count) karakter")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                }

                ZStack(alignment: .topLeading) {
                    TextEditor(text: $quoteText)
                        .font(AppTypography.literata(.semiBold, size: 17, relativeTo: .body))
                        .frame(minHeight: 130)
                        .padding(8)
                        .background(AppColors.secondarySurface)
                        .clipShape(RoundedRectangle(cornerRadius: AppRadius.field, style: .continuous))

                    if quoteText.isEmpty && !isProcessing {
                        Text("Kitaptan bir alıntı yazın veya sayfayı tarayın...")
                            .font(AppTypography.literata(.semiBold, size: 17, relativeTo: .body))
                            .foregroundStyle(.tertiary)
                            .padding(.top, 16)
                            .padding(.leading, 14)
                            .allowsHitTesting(false)
                    }
                }
                .overlay(
                    RoundedRectangle(cornerRadius: AppRadius.field, style: .continuous)
                        .stroke(Color(.separator).opacity(0.5), lineWidth: 1)
                )
            }

            // MARK: - Additional Details (Sayfa No & Not)
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                Text("Detaylar")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)

                VStack(spacing: 12) {
                    HStack {
                        Image(systemName: "doc.text")
                            .foregroundStyle(AppColors.primary)
                            .frame(width: 24)
                        Text("Sayfa Numarası")
                            .font(.subheadline)
                        Spacer()
                        TextField("Örn: 42", text: $pageInput)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 90)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(AppColors.secondarySurface)
                            .clipShape(RoundedRectangle(cornerRadius: AppRadius.sm, style: .continuous))
                    }

                    Divider()

                    HStack(alignment: .top) {
                        Image(systemName: "note.text")
                            .foregroundStyle(AppColors.primary)
                            .frame(width: 24)
                            .padding(.top, 4)
                        TextField("Kişisel Not (İsteğe bağlı)", text: $noteInput, axis: .vertical)
                            .font(.subheadline)
                            .lineLimit(1...3)
                    }
                }
                .padding(AppSpacing.md)
                .background(
                    RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous)
                        .fill(AppColors.secondarySurface)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous)
                        .stroke(Color(.separator).opacity(0.4), lineWidth: 1)
                )
            }
        }
    }
}
