//
//  CardPressButtonStyle.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 22.11.2026.
//

import SwiftUI

/// Press feedback for tappable cards and pills: a subtle 0.97 scale with a fast ease-out.
/// Reduce Motion keeps only the dim.
struct CardPressButtonStyle: ButtonStyle {
    var pressedOpacity: Double = 0.9
    var pressedScale: CGFloat = 0.97

    func makeBody(configuration: Configuration) -> some View {
        PressEffect(isPressed: configuration.isPressed, pressedOpacity: pressedOpacity, pressedScale: pressedScale) {
            configuration.label
        }
    }
}

// MARK: - Action Button Style
/// Shared look for full-width action buttons (start reading, finish, complete, empty-state CTA).
/// `.filled` uses `primaryFill` + `onPrimaryFill` so white text keeps its contrast in dark mode;
/// `.tinted` is the quieter secondary action next to it.
struct ActionButtonStyle: ButtonStyle {
    enum Prominence { case filled, tinted }

    var prominence: Prominence = .filled
    var height: CGFloat = 48

    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        PressEffect(isPressed: configuration.isPressed, pressedOpacity: 0.92, pressedScale: 0.97) {
            configuration.label
                .font(AppTypography.headline)
                .lineLimit(1)
                .frame(maxWidth: .infinity)
                .frame(minHeight: height)
                .padding(.horizontal, AppSpacing.md)
                .background(prominence == .filled ? AppColors.primaryFill : AppColors.primaryLight)
                .foregroundStyle(prominence == .filled ? AppColors.onPrimaryFill : AppColors.primary)
                .clipShape(RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous))
                .opacity(isEnabled ? 1 : 0.45)
        }
    }
}

// MARK: - Press Effect
private struct PressEffect<Label: View>: View {
    let isPressed: Bool
    let pressedOpacity: Double
    let pressedScale: CGFloat
    @ViewBuilder let label: () -> Label

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        label()
            .opacity(isPressed ? pressedOpacity : 1)
            .scaleEffect(isPressed && !reduceMotion ? pressedScale : 1)
            .animation(AppAnimation.press, value: isPressed)
    }
}
