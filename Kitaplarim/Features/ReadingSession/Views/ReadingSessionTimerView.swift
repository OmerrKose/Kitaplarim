//
//  ReadingSessionTimerView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI

struct ReadingSessionTimerView: View {
    let elapsedTime: TimeInterval
    let timerActive: Bool
    let formattedTimer: String
    let onToggleTimer: () -> Void
    let onFinishSession: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .stroke(AppColors.accent.opacity(0.12), lineWidth: 12)
                    .frame(width: 210, height: 210)

                Circle()
                    .trim(from: 0, to: min(1.0, CGFloat(elapsedTime.truncatingRemainder(dividingBy: 3600)) / 3600.0))
                    .stroke(
                        LinearGradient(colors: [AppColors.accent, AppColors.accent.opacity(0.7)], startPoint: .topLeading, endPoint: .bottomTrailing),
                        style: StrokeStyle(lineWidth: 12, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .frame(width: 210, height: 210)
                    .animation(.linear(duration: 1.0), value: elapsedTime)

                VStack(spacing: 6) {
                    Text(formattedTimer)
                        .font(.system(size: 42, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.primary)

                    HStack(spacing: 6) {
                        Circle()
                            .fill(timerActive ? Color.green : Color.orange)
                            .frame(width: 8, height: 8)
                        Text(timerActive ? "Okunuyor..." : "Duraklatıldı")
                            .font(.caption.bold())
                            .foregroundStyle(timerActive ? .primary : .secondary)
                    }
                }
            }
            .padding(.vertical, 8)

            // Ergonomic Primary Controls (54pt height)
            HStack(spacing: 14) {
                Button {
                    onToggleTimer()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: timerActive ? "pause.fill" : "play.fill")
                            .font(.headline)
                        Text(timerActive ? "Duraklat" : "Devam Et")
                            .font(.headline)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 54)
                    .background(AppColors.accent.opacity(0.14))
                    .foregroundStyle(AppColors.accent)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(.plain)

                Button {
                    onFinishSession()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.headline)
                        Text("Bitir")
                            .font(.headline)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 54)
                    .background(AppColors.accent)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(.plain)
            }
        }
    }
}
