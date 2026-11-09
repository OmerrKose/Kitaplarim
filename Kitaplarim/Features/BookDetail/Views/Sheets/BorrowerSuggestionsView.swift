//
//  BorrowerSuggestionsView.swift
//  Kitaplarim
//
//  Horizontal scrollable chip list of previous borrowers for quick selection.
//

import SwiftUI

struct BorrowerSuggestionsView: View {
    let suggestions: [String]
    let onSelect: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Önceki Ödünç Alanlar")
                .font(.caption.weight(.medium))
                .foregroundStyle(AppColors.secondaryText)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(suggestions, id: \.self) { name in
                        Button {
                            HapticManager.selection()
                            onSelect(name)
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "person.fill")
                                    .font(.system(size: 10))
                                Text(name)
                                    .font(.caption.weight(.medium))
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(AppColors.secondarySurface)
                            .foregroundStyle(AppColors.primaryText)
                            .clipShape(Capsule())
                            .appCapsuleBorder(color: AppColors.border)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Önerilen kişi: \(name)")
                    }
                }
                .padding(.vertical, 2)
            }
        }
        .padding(.vertical, 4)
    }
}
