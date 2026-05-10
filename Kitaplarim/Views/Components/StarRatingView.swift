//
//  StarRatingView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 20.02.2026.
//

import SwiftUI

struct StarRatingView: View {
    @Binding var rating: Int

    var body: some View {
        HStack(spacing: 6) {
            ForEach(1...5, id: \.self) { star in
                Image(systemName: star <= rating ? "star.fill" : "star")
                    .foregroundStyle(star <= rating ? .yellow : .white.opacity(0.5))
                    .font(.title3)
                    .onTapGesture {
                        withAnimation(.spring(response: 0.2, dampingFraction: 0.5)) { rating = star }
                    }
                    .scaleEffect(star == rating ? 1.2 : 1.0)
                    .animation(.spring(response: 0.2), value: rating)
            }
        }
    }
}
