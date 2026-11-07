//
//  ReadingStatusBadge.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 29.08.2026.
//

import SwiftUI

struct ReadingStatusBadge: View {
    enum Style {
        case standard
        case onCover
    }

    let status: ReadingStatus
    var isCompact: Bool = false
    var style: Style = .standard

    var body: some View {
        HStack(spacing: isCompact ? 3 : 4) {
            Image(systemName: status.icon)
                .font(.system(size: isCompact ? 8 : 9, weight: .bold))
            Text(status.localizedKey)
                .font(isCompact ? AppTypography.statusBadgeSmall : AppTypography.statusBadgeLarge)
        }
        .foregroundStyle(style == .onCover ? Color.white : status.color)
        .padding(.horizontal, isCompact ? 8 : 10)
        .padding(.vertical, isCompact ? 3 : 4)
        .background {
            if style == .onCover {
                ZStack {
                    Capsule().fill(.ultraThinMaterial)
                    Capsule().fill(status.color.opacity(0.88))
                }
            } else {
                status.color.opacity(0.12)
            }
        }
        .clipShape(Capsule())
        .overlay(
            Capsule()
                .strokeBorder(
                    style == .onCover ? Color.white.opacity(0.3) : status.color.opacity(0.32),
                    lineWidth: 0.75
                )
        )
        .shadow(color: style == .onCover ? Color.black.opacity(0.2) : .clear, radius: 2, x: 0, y: 1)
    }
}
