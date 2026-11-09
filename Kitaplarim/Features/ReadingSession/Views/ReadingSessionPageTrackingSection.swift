//
//  ReadingSessionPageTrackingSection.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI

struct ReadingSessionPageTrackingSection: View {
    let startPage: Int
    @Binding var endPage: Int
    let maxPages: Int
    let elapsedTime: TimeInterval

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("Okunan Sayfa Takibi", systemImage: "book.pages")
                    .font(.headline)
                Spacer()
                if endPage > startPage {
                    Text("+\(endPage - startPage) Sayfa")
                        .font(.caption.bold())
                        .foregroundStyle(.green)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.green.opacity(0.12))
                        .clipShape(Capsule())
                }
            }

            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Başlangıç")
                        .font(.caption2.bold())
                        .foregroundStyle(.secondary)
                    Text("\(startPage)")
                        .font(.title2.bold())
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 14))

                VStack(alignment: .leading, spacing: 4) {
                    Text("Şu Anki / Bitiş Sayfası")
                        .font(.caption2.bold())
                        .foregroundStyle(.secondary)
                    HStack {
                        TextField("Sayfa", value: $endPage, format: .number)
                            .font(.title2.bold())
                            .keyboardType(.numberPad)
                            .foregroundStyle(AppColors.accent)

                        Stepper("", value: $endPage, in: startPage...maxPages)
                            .labelsHidden()
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 14))
            }

            // Quick Add Page Chips (+1, +5, +10, +20)
            HStack(spacing: 10) {
                Text("Hızlı Ekle:")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)

                ForEach([1, 5, 10, 20], id: \.self) { increment in
                    Button {
                        let newPage = min(maxPages, endPage + increment)
                        withAnimation(.spring(response: 0.25)) {
                            endPage = newPage
                        }
                        HapticManager.impact(.light)
                    } label: {
                        Text("+\(increment)")
                            .font(.subheadline.bold())
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Color(.tertiarySystemGroupedBackground))
                            .foregroundStyle(.primary)
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(AppColors.accent.opacity(0.3), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
            }

            // Live Stats calculation
            if endPage > startPage && elapsedTime >= 15 {
                let pagesRead = endPage - startPage
                let minutes = elapsedTime / 60.0
                let pace = minutes / Double(pagesRead)
                HStack {
                    Image(systemName: "bolt.fill")
                        .foregroundStyle(.indigo)
                    Text("\(pagesRead) sayfa okundu • Ortalama Hız: \(String(format: "%.1f", pace)) dk / sayfa")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)
                    Spacer()
                }
                .padding(.horizontal, 4)
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }
}
