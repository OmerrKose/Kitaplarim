//
//  BookmarkProgressBar.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 05.11.2026.
//

import SwiftUI

/// Bookmark ribbon shape: rectangle with a V-notch cut at the bottom.
struct BookmarkRibbonShape: Shape {
    var notchDepthRatio: CGFloat = 0.35

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let notchY = rect.maxY - (rect.width * notchDepthRatio)
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.midX, y: notchY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

/// Editorial bookmark-style progress bar:
/// A 2–3pt primary filled segment over a dotted border track, with a small ribbon marker.
struct BookmarkProgressBar: View {
    let progress: Double
    var height: CGFloat = 2.5
    var ribbonSize: CGSize = CGSize(width: 6, height: 9)

    private var clampedProgress: CGFloat {
        CGFloat(min(max(progress, 0.0), 1.0))
    }

    var body: some View {
        GeometryReader { geometry in
            let totalWidth = geometry.size.width
            let fillWidth = totalWidth * clampedProgress
            let midY = geometry.size.height / 2

            ZStack(alignment: .leading) {
                // Dotted track (2-3 dash)
                Path { path in
                    path.move(to: CGPoint(x: 0, y: midY))
                    path.addLine(to: CGPoint(x: totalWidth, y: midY))
                }
                .stroke(
                    AppColors.border,
                    style: StrokeStyle(lineWidth: height, lineCap: .butt, dash: [2, 3])
                )

                // Primary filled segment
                if fillWidth > 0 {
                    Path { path in
                        path.move(to: CGPoint(x: 0, y: midY))
                        path.addLine(to: CGPoint(x: fillWidth, y: midY))
                    }
                    .stroke(
                        AppColors.primary,
                        style: StrokeStyle(lineWidth: height, lineCap: .round)
                    )
                }

                // Ribbon marker at current position
                BookmarkRibbonShape()
                    .fill(AppColors.primary)
                    .frame(width: ribbonSize.width, height: ribbonSize.height)
                    .shadow(color: .black.opacity(0.18), radius: 1, x: 0, y: 1)
                    .position(
                        x: max(ribbonSize.width / 2, min(fillWidth, totalWidth - ribbonSize.width / 2)),
                        y: midY
                    )
            }
        }
        .frame(height: max(height, ribbonSize.height) + 2)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Okuma ilerlemesi")
        .accessibilityValue("%\(Int(clampedProgress * 100))")
    }
}
