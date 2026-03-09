//
//  DetailItem.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 20.02.2026.
//

import SwiftUI

struct DetailItem: View {
    let title: String
    let value: String
    var icon: String = "info.circle"

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon).foregroundStyle(.indigo).frame(width: 18)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.caption).foregroundStyle(.secondary)
                Text(value).font(.subheadline.weight(.medium)).lineLimit(2)
            }
        }
    }
}
