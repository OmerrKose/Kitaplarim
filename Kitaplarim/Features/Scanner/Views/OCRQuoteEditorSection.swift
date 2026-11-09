//
//  OCRQuoteEditorSection.swift
//  Kitaplarim
//
//  Quote text editor, page number input, and personal note field for OCR scanned quotes.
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
                        .font(.system(.body, design: .serif))
                        .frame(minHeight: 130)
                        .padding(8)
                        .background(Color(.secondarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12))

                    if quoteText.isEmpty && !isProcessing {
                        Text("Kitaptan bir alıntı yazın veya sayfayı tarayın...")
                            .font(.system(.body, design: .serif))
                            .foregroundStyle(.tertiary)
                            .padding(.top, 16)
                            .padding(.leading, 14)
                            .allowsHitTesting(false)
                    }
                }
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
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
                            .background(Color(.tertiarySystemGroupedBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }

                    Divider()

                    HStack(alignment: .top) {
                        Image(systemName: "note.text")
                            .foregroundStyle(.indigo)
                            .frame(width: 24)
                            .padding(.top, 4)
                        TextField("Kişisel Not (İsteğe bağlı)", text: $noteInput, axis: .vertical)
                            .font(.subheadline)
                            .lineLimit(1...3)
                    }
                }
                .padding(AppSpacing.md)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color(.secondarySystemGroupedBackground))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color(.separator).opacity(0.4), lineWidth: 1)
                )
            }
        }
    }
}
