//
//  ReadingGoalCard.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.02.2026.
//

import SwiftUI

struct ReadingGoalCard: View {
    let currentYear: Int
    let currentFinished: Int
    @Binding var yearlyGoal: Int
    let statusText: String

    @State private var showingEditSheet = false

    private var progressFraction: Double {
        guard yearlyGoal > 0 else { return 0 }
        return min(1.0, Double(currentFinished) / Double(yearlyGoal))
    }

    private var percentageText: String {
        let pct = Int(progressFraction * 100)
        return "%\(pct)"
    }

    var body: some View {
        VStack(spacing: AppSpacing.md) {
            // Header: Title & Year Selector indicator + Edit button
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(String(currentYear)) Okuma Hedefi")
                        .font(.headline)
                        .foregroundStyle(.primary)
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
                        .animation(.spring(response: 0.8, dampingFraction: 0.7), value: progressFraction)

                    VStack(spacing: 2) {
                        Text(percentageText)
                            .font(AppTypography.title)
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
                            .foregroundStyle(AppColors.success)
                        Text("Okunan:")
                            .font(AppTypography.subheadline)
                            .foregroundStyle(AppColors.textSecondary)
                        Spacer()
                        Text("\(currentFinished) kitap")
                            .font(AppTypography.subheadlineBold)
                    }

                    HStack {
                        Image(systemName: "target")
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
                            .foregroundStyle(AppColors.warning)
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
        .padding(AppSpacing.md)
        .background(AppColors.card)
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.large, style: .continuous))
        .appSubtleBorder(radius: AppRadius.large)
        .appShadow(AppShadow.subtle)
        .sheet(isPresented: $showingEditSheet) {
            EditGoalSheet(yearlyGoal: $yearlyGoal, year: currentYear)
        }
    }
}

// MARK: - Edit Goal Sheet

struct EditGoalSheet: View {
    @Binding var yearlyGoal: Int
    let year: Int
    @Environment(\.dismiss) private var dismiss
    @State private var tempGoal: Int = 12

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(spacing: 16) {
                        Text("\(String(year)) yılı için kaç kitap okumayı hedefliyorsun?")
                            .font(.subheadline)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.secondary)
                            .padding(.top, 8)

                        HStack(spacing: 20) {
                            Button {
                                if tempGoal > 1 { tempGoal -= 1 }
                            } label: {
                                Image(systemName: "minus.circle.fill")
                                    .font(.system(size: 36))
                                    .foregroundStyle(AppColors.primary)
                            }
                            .buttonStyle(.plain)

                            Text("\(tempGoal)")
                                .font(.system(size: 44, weight: .bold, design: .rounded))
                                .frame(minWidth: 80)

                            Button {
                                tempGoal += 1
                            } label: {
                                Image(systemName: "plus.circle.fill")
                                    .font(.system(size: 36))
                                    .foregroundStyle(AppColors.primary)
                            }
                            .buttonStyle(.plain)
                        }

                        Stepper("", value: $tempGoal, in: 1...300)
                            .labelsHidden()
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                }
            }
            .navigationTitle("Okuma Hedefini Düzenle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("İptal") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") {
                        yearlyGoal = tempGoal
                        dismiss()
                    }
                    .fontWeight(.bold)
                }
            }
            .onAppear {
                tempGoal = yearlyGoal
            }
        }
    }
}
