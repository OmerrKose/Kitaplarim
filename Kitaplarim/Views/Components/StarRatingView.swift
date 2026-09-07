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

/// Read-only compact star rating display for cards and list rows
struct StarRatingDisplayView: View {
    let rating: Int
    var maxRating: Int = 5
    var size: CGFloat = 9

    var body: some View {
        HStack(spacing: 2) {
            ForEach(1...maxRating, id: \.self) { star in
                Image(systemName: star <= rating ? "star.fill" : "star")
                    .font(.system(size: size))
                    .foregroundStyle(star <= rating ? Color.orange : Color(.systemGray4))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(rating) / \(maxRating) yıldız")
    }
}
