//
//  View+CardStyle.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 29.08.2026.
//

import SwiftUI

struct AppCardModifier: ViewModifier {
    var cornerRadius: CGFloat = AppRadius.large
    var padding: CGFloat = AppSpacing.cardPadding
    var strokeColor: Color = AppColors.border
    var backgroundColor: Color = AppColors.card

    func body(content: Content) -> some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(backgroundColor)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(strokeColor, lineWidth: 0.75)
            )
    }
}

extension View {
    /// Applies the standard modern rounded card container style with subtle border and padding
    func appCardStyle(
        cornerRadius: CGFloat = AppRadius.large,
        padding: CGFloat = AppSpacing.cardPadding,
        backgroundColor: Color = AppColors.card,
        strokeColor: Color = AppColors.border
    ) -> some View {
        self.modifier(AppCardModifier(
            cornerRadius: cornerRadius,
            padding: padding,
            strokeColor: strokeColor,
            backgroundColor: backgroundColor
        ))
    }

    /// Adds a subtle native border to any continuous rounded rectangle shape
    func appSubtleBorder(
        radius: CGFloat = AppRadius.large,
        color: Color = AppColors.border,
        lineWidth: CGFloat = 0.75
    ) -> some View {
        self.overlay(
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .stroke(color, lineWidth: lineWidth)
        )
    }

    /// Adds a subtle capsule/pill border that matches Capsule() clip shapes without rectangular corners
    func appCapsuleBorder(
        color: Color = AppColors.border,
        lineWidth: CGFloat = 0.75
    ) -> some View {
        self.overlay(
            Capsule()
                .strokeBorder(color, lineWidth: lineWidth)
        )
    }

    /// Keeps the navigation bar background transparent while retaining the subtle iOS scroll-edge blur
    func transparentNavigationBar() -> some View {
        self
            .toolbarBackground(.hidden, for: .navigationBar)
    }
}
