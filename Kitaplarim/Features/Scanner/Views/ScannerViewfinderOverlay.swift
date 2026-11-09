//
//  ScannerViewfinderOverlay.swift
//  Kitaplarim
//
//  Dimmed overlay with rounded cutout and animated border for the camera viewfinder.
//

import SwiftUI

struct ScannerViewfinderOverlay: View {
    let viewfinderWidth: CGFloat
    let viewfinderHeight: CGFloat
    let cornerRadius: CGFloat
    let isLookingUp: Bool
    let geometry: GeometryProxy

    var body: some View {
        let centerX = geometry.size.width / 2
        let centerY = geometry.size.height / 2

        // Dimmed overlay with precise cutout
        ZStack {
            Color.black.opacity(0.5).ignoresSafeArea()
            RoundedRectangle(cornerRadius: cornerRadius)
                .frame(width: viewfinderWidth, height: viewfinderHeight)
                .position(x: centerX, y: centerY)
                .blendMode(.destinationOut)
        }
        .compositingGroup()
        .allowsHitTesting(false)

        // Viewfinder border
        RoundedRectangle(cornerRadius: cornerRadius)
            .stroke(isLookingUp ? AppColors.primary : Color.white, lineWidth: 2.5)
            .frame(width: viewfinderWidth, height: viewfinderHeight)
            .position(x: centerX, y: centerY)
            .shadow(
                color: isLookingUp ? AppColors.primary.opacity(0.8) : Color.white.opacity(0.4),
                radius: 6
            )
            .allowsHitTesting(false)
    }
}
