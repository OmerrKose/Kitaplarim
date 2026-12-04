//
//  PaperBackground.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 05.11.2026.
//

import SwiftUI

/// Seamless, low-overhead editorial paper texture background.
struct PaperBackground: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            AppColors.background

            Image("PaperGrain")
                .resizable(resizingMode: .tile)
                .opacity(colorScheme == .dark ? 0.04 : 0.03)
        }
        .ignoresSafeArea()
    }
}

struct PaperBackgroundModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(PaperBackground())
    }
}

extension View {
    /// Applies the editorial paper background with subtle noise grain.
    func paperBackground() -> some View {
        self.modifier(PaperBackgroundModifier())
    }
}

extension View {
    /// Paper background for `Form` / `List` screens: hides the system grouped gray so the warm canvas shows through.
    func paperListBackground() -> some View {
        scrollContentBackground(.hidden).paperBackground()
    }
}
