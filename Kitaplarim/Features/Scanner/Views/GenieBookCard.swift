//
//  GenieBookCard.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 09.11.2026.
//

import SwiftUI

struct FlyingBook: Identifiable {
    let id = UUID()
    let item: BookItem
}

struct GenieBookCard: View {
    let item: BookItem
    let startPosition: CGPoint
    let endPosition: CGPoint
    let onFinish: () -> Void

    @State private var offset: CGSize = .zero
    @State private var scale: CGFloat = 1.0
    @State private var opacity: Double = 1.0
    @State private var rotation: Double = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 8) {
            Group {
                if let url = item.thumbnailURL {
                    CachedAsyncImage(url: url) { img in
                        img.resizable().aspectRatio(contentMode: .fill)
                    } placeholder: {
                        AppColors.secondarySurface
                    }
                } else {
                    AppColors.secondarySurface
                        .overlay(Image(systemName: "book.closed").foregroundStyle(.white))
                }
            }
            .frame(width: 28, height: 40)
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.cover, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .font(.caption.bold())
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                if let author = item.authors.first {
                    Text(author)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.md, style: .continuous))
        .shadow(radius: 6)
        .scaleEffect(scale)
        .opacity(opacity)
        .rotationEffect(.degrees(rotation))
        .offset(offset)
        .position(startPosition)
        .onAppear {
            let dx = endPosition.x - startPosition.x
            let dy = endPosition.y - startPosition.y

            if reduceMotion {
                // No flight: a short fade where it was scanned.
                withAnimation(AppAnimation.easeOut.delay(0.35), completionCriteria: .logicallyComplete) {
                    opacity = 0
                } completion: {
                    onFinish()
                }
            } else {
                withAnimation(.spring(response: 0.25, dampingFraction: 0.6)) {
                    scale = 1.1
                }
                withAnimation(.spring(response: 0.55, dampingFraction: 0.8).delay(0.15)) {
                    offset = CGSize(width: dx, height: dy)
                    scale = 0.15
                    rotation = Double.random(in: -20...20)
                }
                // Fade as it lands; ease-out so it starts disappearing immediately instead of lingering.
                withAnimation(.easeOut(duration: 0.15).delay(0.55), completionCriteria: .logicallyComplete) {
                    opacity = 0
                } completion: {
                    onFinish()
                }
            }
        }
    }
}
