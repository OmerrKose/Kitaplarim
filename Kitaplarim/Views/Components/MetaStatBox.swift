//
//  MetaStatBox.swift
//  Kitaplarim
//
//  BookDetailView ve BookPreviewDetail'de private struct olarak iki kez kopyalanmıştı.
//  Tek yere çıkarıldı.
//

import SwiftUI

/// App Store tarzı küçük istatistik kutusu (başlık üstte, değer altta).
struct MetaStatBox: View {
    let title: String
    let value: String

    var body: some View {
        VStack(spacing: 4) {
            Text(title.uppercased())
                .font(.caption2)
                .fontWeight(.bold)
                .foregroundStyle(.secondary)

            Text(value)
                .font(.subheadline)
                .fontWeight(.bold)
                .foregroundStyle(.primary)
                .lineLimit(1)
        }
    }
}
