//
//  DashboardMetricTileView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI

struct DashboardMetricTileView: View {
    let title: String
    let value: String
    let unit: String
    let icon: String
    let color: Color
    var showsChevron: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(color)
                    .font(.title3)
                Spacer()
                if showsChevron {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(AppColors.textTertiary)
                }
            }
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(value)
                        .font(AppTypography.literata(.bold, size: 24, relativeTo: .title2))
                        .monospacedDigit()
                        .foregroundStyle(AppColors.primaryText)
                        .contentTransition(.numericText())
                    Text(unit)
                        .font(.caption)
                        .foregroundStyle(AppColors.secondaryText)
                }
                Text(title)
                    .font(.caption)
                    .foregroundStyle(AppColors.secondaryText)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .appCardStyle()
    }
}
