//
//  ReadingStatusBadge.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 29.08.2026.
//

import SwiftUI

struct ReadingStatusBadge: View {
    let status: ReadingStatus
    var isCompact: Bool = false

    var body: some View {
        HStack(spacing: isCompact ? 3 : 4) {
            Image(systemName: status.icon)
                .font(.system(size: isCompact ? 8 : 9, weight: .bold))
            Text(status.localizedKey)
                .font(isCompact ? AppTypography.statusBadgeSmall : AppTypography.statusBadgeLarge)
        }
        .foregroundStyle(status.color)
        .padding(.horizontal, isCompact ? 8 : 10)
        .padding(.vertical, isCompact ? 3 : 4)
        .background(status.color.opacity(0.12))
        .clipShape(Capsule())
        .overlay(
            Capsule()
                .strokeBorder(status.color.opacity(0.32), lineWidth: 0.75)
        )
    }
}
