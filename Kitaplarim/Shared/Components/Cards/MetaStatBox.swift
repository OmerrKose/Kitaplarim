//
//  MetaStatBox.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 24.05.2026.
//

import SwiftUI

/// App Store tarzı küçük istatistik kutusu (başlık üstte, değer altta).
struct MetaStatBox: View {
    let title: String
    let value: String
    var maxWidth: CGFloat = 110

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
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .truncationMode(.tail)
                .frame(maxWidth: maxWidth)
        }
    }
}
