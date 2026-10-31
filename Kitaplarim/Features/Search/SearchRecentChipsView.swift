//
//  SearchRecentChipsView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.10.2026.
//

import SwiftUI

struct SearchRecentChipsView: View {
    let recentSearches: [RecentSearch]
    let onSelect: (RecentSearch) -> Void
    let onClear: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Son Aramalar")
                    .font(.system(size: 17, weight: .bold))
                Spacer()
                Button("Temizle", action: onClear)
                    .font(.system(size: 14))
                    .foregroundStyle(Color.accentColor)
            }
            .padding(.horizontal, 16)

            FlowLayout(spacing: 8) {
                ForEach(recentSearches) { recent in
                    FilterChip(
                        title: recent.displayText,
                        systemImage: "clock",
                        isSelected: false
                    ) {
                        onSelect(recent)
                    }
                }
            }
            .padding(.horizontal, 16)
        }
        .padding(.top, 20)
    }
}
