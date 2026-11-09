//
//  TopAuthorsSectionView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI

struct TopAuthorsSectionView: View {
    let topAuthors: [AuthorDistribution]

    var body: some View {
        if !topAuthors.isEmpty {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                HStack {
                    Text("En Çok Okunan Yazarlar")
                        .font(AppTypography.cardTitle)
                        .foregroundStyle(AppColors.primaryText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                    Spacer()
                    Image(systemName: "person.2.fill")
                        .foregroundStyle(AppColors.primary)
                }

                VStack(spacing: 0) {
                    ForEach(Array(topAuthors.enumerated()), id: \.element.id) { index, author in
                        HStack {
                            Text("\(index + 1)")
                                .font(.caption.bold())
                                .foregroundStyle(AppColors.tertiaryText)
                                .frame(width: 20, alignment: .leading)

                            Text(author.name)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(AppColors.primaryText)

                            Spacer()

                            Text("\(author.count) kitap")
                                .font(.subheadline)
                                .foregroundStyle(AppColors.secondaryText)
                        }
                        .padding(.vertical, 8)

                        if index < topAuthors.count - 1 {
                            Divider()
                        }
                    }
                }
            }
            .appCardStyle()
        }
    }
}
