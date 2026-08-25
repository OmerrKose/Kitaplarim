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
                        .font(.subheadline.bold())
                        .foregroundStyle(Color.indigo)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.indigo.opacity(0.1))
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }

            // Main Progress Section: Ring + Stat Counter
            HStack(spacing: AppSpacing.lg) {
                // Animated Circular Progress Ring
                ZStack {
                    Circle()
                        .stroke(Color.indigo.opacity(0.15), lineWidth: 12)
                    Circle()
                        .trim(from: 0, to: progressFraction)
                        .stroke(
                            LinearGradient(
                                colors: [.indigo, .purple],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            style: StrokeStyle(lineWidth: 12, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .animation(.spring(response: 0.8, dampingFraction: 0.7), value: progressFraction)

                    VStack(spacing: 2) {
                        Text(percentageText)
                            .font(.title2.bold())
                            .foregroundStyle(.primary)
                        Text("\(currentFinished)/\(yearlyGoal)")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(width: 90, height: 90)

                // Detail Metrics Breakdown
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                        Text("Okunan:")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(currentFinished) kitap")
                            .font(.subheadline.bold())
                    }

                    HStack {
                        Image(systemName: "target")
                            .foregroundStyle(.indigo)
                        Text("Hedef:")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(yearlyGoal) kitap")
                            .font(.subheadline.bold())
                    }

                    HStack {
                        Image(systemName: "flag.checkered")
                            .foregroundStyle(.orange)
                        Text("Kalan:")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(max(0, yearlyGoal - currentFinished)) kitap")
                            .font(.subheadline.bold())
                    }
                }
            }
        }
        .padding(AppSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemGroupedBackground))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color(.separator).opacity(0.5), lineWidth: 1)
        )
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
                                    .foregroundStyle(.indigo)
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
                                    .foregroundStyle(.indigo)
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
