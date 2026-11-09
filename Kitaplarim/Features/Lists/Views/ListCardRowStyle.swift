//
//  ListCardRowStyle.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI

struct ListCardRowModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(.horizontal, AppSpacing.md)
            .padding(.vertical, AppSpacing.sm)
            .background(AppColors.card)
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous)
                    .strokeBorder(AppColors.border, lineWidth: 1)
            )
    }
}

struct ListReorderRowModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
            .listRowInsets(EdgeInsets(top: 5, leading: 16, bottom: 5, trailing: 16))
            .deleteDisabled(true)
    }
}

extension View {
    /// Applies standard list card styling (background, padding, corner radius, and subtle border).
    func listCardRowStyle() -> some View {
        modifier(ListCardRowModifier())
    }

    /// Applies standard reorder list row styling (hidden separator, transparent background, custom insets).
    func listReorderRowStyle() -> some View {
        modifier(ListReorderRowModifier())
    }
}

/// A transparent row placed at the bottom of a reorder List that exits reorder mode when tapped.
struct ListReorderDismissArea: View {
    var onDismiss: () -> Void

    var body: some View {
        Color.clear
            .frame(height: 80)
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
            .listRowInsets(EdgeInsets())
            .deleteDisabled(true)
            .contentShape(Rectangle())
            .onTapGesture {
                withAnimation {
                    onDismiss()
                }
            }
    }
}
