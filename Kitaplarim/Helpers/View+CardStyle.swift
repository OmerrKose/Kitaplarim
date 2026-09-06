//
//  View+CardStyle.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 29.08.2026.
//

import SwiftUI

struct AppCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 16
    var padding: CGFloat = 16
    var strokeColor: Color = Color(.separator).opacity(0.4)
    var backgroundColor: Color = Color(.secondarySystemGroupedBackground)

    func body(content: Content) -> some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(backgroundColor)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(strokeColor, lineWidth: 1)
            )
    }
}

extension View {
    /// Applies the standard modern rounded card container style with subtle border and padding
    func appCardStyle(
        cornerRadius: CGFloat = 16,
        padding: CGFloat = 16,
        backgroundColor: Color = Color(.secondarySystemGroupedBackground),
        strokeColor: Color = Color(.separator).opacity(0.4)
    ) -> some View {
        self.modifier(AppCardModifier(
            cornerRadius: cornerRadius,
            padding: padding,
            strokeColor: strokeColor,
            backgroundColor: backgroundColor
        ))
    }
}
