//
//  ReadingGoalCard.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.02.2026.
//

import SwiftUI

public struct ReadingGoalCard: View {
    let currentYear: Int
    let currentFinished: Int
    @Binding var yearlyGoal: Int
    let statusText: String

    @State private var showingEditSheet = false

    public init(
        currentYear: Int,
        currentFinished: Int,
        yearlyGoal: Binding<Int>,
        statusText: String
    ) {
        self.currentYear = currentYear
        self.currentFinished = currentFinished
        self._yearlyGoal = yearlyGoal
        self.statusText = statusText
    }

    private var progressFraction: Double {
        guard yearlyGoal > 0 else { return 0 }
        return min(1.0, Double(currentFinished) / Double(yearlyGoal))
    }

    private var percentageText: String {
        let pct = Int(progressFraction * 100)
        return "%\(pct)"
    }

    public var body: some View {
        VStack(spacing: AppSpacing.md) {
            Rectangle()
                .fill(AppColors.border)
                .frame(height: 0.5)

            // Header: Title & Year Selector indicator + Edit button
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(String(currentYear)) Okuma Hedefi")
                        .font(AppTypography.cardTitle)
                        .foregroundStyle(AppColors.primaryText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                    Text(statusText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Button {
                    showingEditSheet = true
                } label: {
                    Label("Düzenle", systemImage: "pencil")
                        .font(AppTypography.subheadlineBold)
                        .foregroundStyle(AppColors.primary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(AppColors.primaryLight)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }

            // Main Progress Section: Ring + Stat Counter
            HStack(spacing: AppSpacing.lg) {
                // Animated Circular Progress Ring
                ZStack {
                    Circle()
                        .stroke(AppColors.primaryLight, lineWidth: 10)
                    Circle()
                        .trim(from: 0, to: progressFraction)
                        .stroke(
                            AppColors.primary,
                            style: StrokeStyle(lineWidth: 10, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .animation(AppAnimation.progressFill, value: progressFraction)

                    VStack(spacing: 2) {
                        Text(percentageText)
                            .font(AppTypography.literata(.bold, size: 28, relativeTo: .title))
                            .monospacedDigit()
                            .foregroundStyle(AppColors.textPrimary)
                        Text("\(currentFinished)/\(yearlyGoal)")
                            .font(AppTypography.captionSmall)
                            .foregroundStyle(AppColors.textSecondary)
                    }
                }
                .frame(width: 88, height: 88)

                // Detail Metrics Breakdown
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .symbolRenderingMode(.monochrome)
                            .foregroundStyle(AppColors.primary)
                        Text("Okunan:")
                            .font(AppTypography.subheadline)
                            .foregroundStyle(AppColors.textSecondary)
                        Spacer()
                        Text("\(currentFinished) kitap")
                            .font(AppTypography.subheadlineBold)
                    }

                    HStack {
                        Image(systemName: "target")
                            .symbolRenderingMode(.monochrome)
                            .foregroundStyle(AppColors.primary)
                        Text("Hedef:")
                            .font(AppTypography.subheadline)
                            .foregroundStyle(AppColors.textSecondary)
                        Spacer()
                        Text("\(yearlyGoal) kitap")
                            .font(AppTypography.subheadlineBold)
                    }

                    HStack {
                        Image(systemName: "flag.checkered")
                            .symbolRenderingMode(.monochrome)
                            .foregroundStyle(AppColors.primary)
                        Text("Kalan:")
                            .font(AppTypography.subheadline)
                            .foregroundStyle(AppColors.textSecondary)
                        Spacer()
                        Text("\(max(0, yearlyGoal - currentFinished)) kitap")
                            .font(AppTypography.subheadlineBold)
                    }
                }
            }
        }
        .padding(.vertical, AppSpacing.xs)
        .sheet(isPresented: $showingEditSheet) {
            EditGoalSheet(yearlyGoal: $yearlyGoal, year: currentYear)
                .appColorScheme()
        }
    }
}
