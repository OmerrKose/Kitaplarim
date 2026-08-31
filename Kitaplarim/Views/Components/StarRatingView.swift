//
//  StarRatingView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 20.02.2026.
//

import SwiftUI

struct StarRatingView: View {
    @Binding var rating: Int
    var maxRating: Int = 5

    var body: some View {
        HStack(spacing: 8) {
            ForEach(1...maxRating, id: \.self) { star in
                let isFilled = star <= rating
                Button {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.6)) {
                        rating = (rating == star) ? 0 : star
                    }
                    HapticManager.impact(.light)
                } label: {
                    Image(systemName: isFilled ? "star.fill" : "star")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(isFilled ? Color.orange : Color(.systemGray3))
                        .frame(width: 32, height: 32)
                        .contentShape(Rectangle())
                        .scaleEffect(isFilled && star == rating ? 1.15 : 1.0)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(Color(.secondarySystemBackground).opacity(0.7))
        .clipShape(Capsule())
    }
}
