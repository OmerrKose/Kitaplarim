//
//  BookFormOptionalDateRow.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 09.11.2026.
//

import SwiftUI

struct BookFormOptionalDateRow: View {
    let icon: String
    let label: String
    @Binding var date: Date?

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(AppColors.accent)
                .frame(width: 22)

            if let unwrapped = date {
                // Tarih seçilmiş: DatePicker + temizle butonu
                DatePicker(
                    label,
                    selection: Binding(
                        get: { unwrapped },
                        set: { date = $0 }
                    ),
                    in: ...Date(),
                    displayedComponents: .date
                )
                .datePickerStyle(.compact)
                .environment(\.locale, Locale(identifier: "tr_TR"))

                Button {
                    withAnimation(AppAnimation.press) { date = nil }
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                        .font(.system(size: 16))
                }
                .buttonStyle(.plain)

            } else {
                // Tarih seçilmemiş: pasif görünüm + dokununca bugünü set et
                Text(label)
                    .foregroundStyle(.primary)
                Spacer()
                Button {
                    withAnimation(AppAnimation.press) { date = Date() }
                } label: {
                    Text("Seç")
                        .font(.subheadline)
                        .foregroundStyle(AppColors.accent)
                }
                .buttonStyle(.plain)
            }
        }
    }
}
