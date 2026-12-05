//
//  RatingDistributionSectionView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI

struct RatingDistributionSectionView: View {
    let ratingDistribution: [RatingDistribution]
    let totalRatedBooksCount: Int
    let averageRating: Double

    var body: some View {
        if totalRatedBooksCount > 0 {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Değerlendirme Dağılımı")
                            .font(AppTypography.cardTitle)
                            .foregroundStyle(AppColors.primaryText)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                        Text("\(totalRatedBooksCount) kitap puanlandı • Ortalama \(String(format: "%.1f", averageRating)) ★")
                            .font(.caption)
                            .foregroundStyle(AppColors.secondaryText)
                    }
                    Spacer()
                    Image(systemName: "star.leadinghalf.filled")
                        .foregroundStyle(AppColors.brass)
                }

                VStack(spacing: 8) {
                    ForEach(ratingDistribution.reversed()) { item in
                        let ratio = totalRatedBooksCount > 0 ? Double(item.count) / Double(totalRatedBooksCount) : 0.0
                        HStack(spacing: 8) {
                            HStack(spacing: 2) {
                                Text("\(item.stars)")
                                    .font(AppTypography.captionSmall.bold())
                                    .foregroundStyle(AppColors.textPrimary)
                                Image(systemName: "star.fill")
                                    .font(.system(size: 9))
                                    .foregroundStyle(AppColors.brass)
                            }
                            .frame(width: 26, alignment: .trailing)

                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule()
                                        .fill(AppColors.secondarySurface)
                                    Capsule()
                                        .fill(AppColors.primary)
                                        .frame(width: max(ratio > 0 ? 6 : 0, geo.size.width * CGFloat(ratio)))
                                }
                            }
                            .frame(height: 8)

                            Text("\(item.count)")
                                .font(AppTypography.captionSmall)
                                .foregroundStyle(AppColors.textSecondary)
                                .frame(width: 24, alignment: .leading)
                        }
                    }
                }
            }
            .appCardStyle()
        }
    }
}
