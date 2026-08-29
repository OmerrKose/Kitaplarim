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
                .font(.system(size: isCompact ? 10 : 11, weight: .semibold))
        }
        .foregroundStyle(status.color)
        .padding(.horizontal, isCompact ? 6 : 8)
        .padding(.vertical, isCompact ? 2 : 3)
        .background(status.color.opacity(0.12))
        .clipShape(Capsule())
    }
}
