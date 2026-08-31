//
//  SplashView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 09.03.2026.
//

import SwiftUI

struct SplashView: View {
    @Binding var isVisible: Bool

    @State private var iconScale: CGFloat = 0.4
    @State private var iconOpacity: Double = 0
    @State private var titleOpacity: Double = 0
    @State private var titleOffset: CGFloat = 16
    @State private var screenOpacity: Double = 1

    var body: some View {
        ZStack {
            // Rich gradient background
            LinearGradient(
                colors: [
                    Color(red: 0.07, green: 0.05, blue: 0.18),
                    Color(red: 0.14, green: 0.08, blue: 0.35)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 20) {
                // App icon with glow
                ZStack {
                    // Soft glow ring
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [Color.indigo.opacity(0.4), .clear],
                                center: .center,
                                startRadius: 20,
                                endRadius: 70
                            )
                        )
                        .frame(width: 140, height: 140)
                        .scaleEffect(iconScale)
                        .phaseAnimator([false, true]) { content, phase in
                            content
                                .scaleEffect(phase ? 1.1 : 1.0)
                                .opacity(phase ? 0.8 : 1.0)
                        } animation: { _ in
                            .easeInOut(duration: 1.5).repeatForever(autoreverses: true)
                        }

                    // Icon background
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color.indigo, Color.purple],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 100, height: 100)
                        .shadow(color: .indigo.opacity(0.5), radius: 20, x: 0, y: 8)

                    Image(systemName: "books.vertical.fill")
                        .font(.system(size: 46, weight: .medium))
                        .foregroundStyle(.white)
                }
                .scaleEffect(iconScale)
                .opacity(iconOpacity)

                // App name
                VStack(spacing: 4) {
                    Text("Kitaplığım")
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text("Kişisel Okuma Takipçisi")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.6))
                }
                .opacity(titleOpacity)
                .offset(y: titleOffset)
            }
        }
        .opacity(screenOpacity)
        .onAppear { runAnimation() }
        .logViewAppearance("SplashView")
        .task {
            try? await Task.sleep(for: .seconds(1.85))
            isVisible = false
        }
    }

    private func runAnimation() {
        // Icon springs in
        withAnimation(.spring(response: 0.55, dampingFraction: 0.65)) {
            iconScale = 1.0
            iconOpacity = 1
        }
        // Title fades & slides up shortly after
        withAnimation(.easeOut(duration: 0.45).delay(0.3)) {
            titleOpacity = 1
            titleOffset = 0
        }
        // Hold, then fade out the whole splash
        withAnimation(.easeInOut(duration: 0.4).delay(1.4)) {
            screenOpacity = 0
        }
    }
}
