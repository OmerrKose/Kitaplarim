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
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .title3) private var starSize: CGFloat = 22
    var body: some View {
        HStack(spacing: 8) {
            ForEach(1...maxRating, id: \.self) { star in
                let isFilled = star <= rating
                Button {
                    let animation = reduceMotion ? Animation.easeInOut(duration: 0.15) : Animation.spring(response: 0.25, dampingFraction: 0.6)
                    withAnimation(animation) {
                        rating = (rating == star) ? 0 : star
                    }
                    HapticManager.impact(.light)
                } label: {
                    Image(systemName: isFilled ? "star.fill" : "star")
                        .font(.system(size: starSize, weight: .semibold))
                        .foregroundStyle(isFilled ? Color.orange : Color(.systemGray3))
                        .frame(width: 36, height: 36)
                        .contentShape(Rectangle())
                        .scaleEffect(isFilled && star == rating && !reduceMotion ? 1.15 : 1.0)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(star) yıldız")
                .accessibilityAddTraits(isFilled ? .isSelected : [])
            }
        }
        .accessibilityElement(children: .contain)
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
    var font: Font = .caption2
    var unselectedColor: Color = Color(.systemGray4)

    init(rating: Int, maxRating: Int = 5, font: Font = .caption2, unselectedColor: Color = Color(.systemGray4)) {
        self.rating = rating
        self.maxRating = maxRating
        self.font = font
        self.unselectedColor = unselectedColor
    }

    init(rating: Int, maxRating: Int = 5, size: CGFloat, unselectedColor: Color = Color(.systemGray4)) {
        self.rating = rating
        self.maxRating = maxRating
        self.font = .system(size: size)
        self.unselectedColor = unselectedColor
    }

    var body: some View {
        HStack(spacing: 2) {
            ForEach(1...maxRating, id: \.self) { star in
                Image(systemName: star <= rating ? "star.fill" : "star")
                    .font(font)
                    .foregroundStyle(star <= rating ? Color.orange : unselectedColor)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(rating) / \(maxRating) yıldız")
    }
}
