//
//  ProgressStepperButton.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 09.11.2026.
//

import SwiftUI

enum ProgressStepDirection {
    case minus
    case plus
}

struct ProgressStepperButton: View {
    let direction: ProgressStepDirection
    let icon: String
    let label: String
    let canStep: () -> Bool
    let stepAction: () -> Void

    /// Drives press-and-hold auto-repeat: an initial delay timer, then a fast repeating one.
    @State private var stepTimer: Timer?
    @State private var isPressed = false

    var body: some View {
        let enabled = canStep()
        Image(systemName: icon)
            .font(.system(size: 18, weight: .bold))
            .frame(width: 42, height: 42)
            .background(AppColors.secondarySurface)
            .foregroundStyle(enabled ? AppColors.textPrimary : AppColors.textTertiary)
            .clipShape(Circle())
            .appCapsuleBorder()
            .scaleEffect(isPressed ? 0.92 : 1.0)
            .opacity(isPressed ? 0.7 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: isPressed)
            .contentShape(Circle())
            .accessibilityElement()
            .accessibilityLabel(label)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction {
                if canStep() { stepAction() }
            }
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        guard canStep(), !isPressed else { return }
                        isPressed = true
                        startRepeating()
                    }
                    .onEnded { _ in
                        stopRepeating()
                    }
            )
            .onDisappear { stopRepeating() }
    }

    /// Steps once, then after a 0.35s hold keeps stepping every 0.08s while pressed.
    private func startRepeating() {
        stepAction()
        stepTimer?.invalidate()
        stepTimer = Timer.scheduledTimer(withTimeInterval: 0.35, repeats: false) { _ in
            Task { @MainActor in
                guard self.isPressed else { return }
                self.stepTimer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { _ in
                    Task { @MainActor in
                        if self.canStep() && self.isPressed {
                            self.stepAction()
                        } else {
                            self.stopRepeating()
                        }
                    }
                }
            }
        }
    }

    /// Ends the press state and cancels any auto-repeat timer.
    private func stopRepeating() {
        isPressed = false
        stepTimer?.invalidate()
        stepTimer = nil
    }
}
