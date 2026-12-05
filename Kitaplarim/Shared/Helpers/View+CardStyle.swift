//
//  View+CardStyle.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 29.08.2026.
//

import SwiftUI

struct AppCardModifier: ViewModifier {
    var cornerRadius: CGFloat = AppRadius.card
    var padding: CGFloat = AppSpacing.cardPadding
    var strokeColor: Color? = nil
    var backgroundColor: Color = AppColors.card
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(padding)
            .background(shape.fill(backgroundColor))
            .overlay {
                if let strokeColor {
                    shape.stroke(strokeColor, lineWidth: 0.75)
                } else if colorScheme == .dark {
                    shape.stroke(AppColors.border.opacity(0.45), lineWidth: 0.75)
                }
            }
            .shadow(
                color: colorScheme == .light ? AppShadow.softCard.color : .clear,
                radius: AppShadow.softCard.radius,
                x: AppShadow.softCard.x,
                y: AppShadow.softCard.y
            )
    }
}

private struct AppCardSurfaceModifier: ViewModifier {
    let shadow: Bool
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous)
        content
            .background(AppColors.card)
            .clipShape(shape)
            .overlay {
                if colorScheme == .dark {
                    shape.stroke(AppColors.border.opacity(0.45), lineWidth: 0.75)
                }
            }
            .shadow(
                color: (shadow && colorScheme == .light) ? AppShadow.softCard.color : .clear,
                radius: AppShadow.softCard.radius,
                x: AppShadow.softCard.x,
                y: AppShadow.softCard.y
            )
    }
}

extension View {
    /// Applies the standard modern rounded card container style with soft light-mode shadow and subtle dark-mode border
    func appCardStyle(
        cornerRadius: CGFloat = AppRadius.card,
        padding: CGFloat = AppSpacing.cardPadding,
        backgroundColor: Color = AppColors.card,
        strokeColor: Color? = nil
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
        radius: CGFloat = AppRadius.card,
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

    /// Standard card surface (card fill, continuous corners, light soft shadow / dark subtle border) without padding.
    func appCardSurface(shadow: Bool = true) -> some View {
        self.modifier(AppCardSurfaceModifier(shadow: shadow))
    }

    /// Makes a card tappable as a button with a card-shaped context menu preview.
    func tappableCard<MenuItems: View>(
        action: @escaping () -> Void,
        @ViewBuilder menu: () -> MenuItems
    ) -> some View {
        let shape = RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous)
        return self
            .contentShape(shape)
            .onTapGesture(perform: action)
            .accessibilityAddTraits(.isButton)
            .contentShape(.contextMenuPreview, shape)
            .contextMenu(menuItems: menu)
    }

    /// Keeps the navigation bar background transparent while retaining the subtle iOS scroll-edge blur
    func transparentNavigationBar() -> some View {
        self
            .toolbarBackground(.hidden, for: .navigationBar)
    }
}
