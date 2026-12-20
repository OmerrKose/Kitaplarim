//
//  EditDailyGoalSheet.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI

public struct EditDailyGoalSheet: View {
    @Binding var dailyGoal: Int
    @Environment(\.dismiss) private var dismiss
    @State private var tempGoal: Int = 20

    private let presets: [Int] = [0, 10, 20, 30, 50, 100]

    public init(dailyGoal: Binding<Int>) {
        self._dailyGoal = dailyGoal
    }

    public var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(spacing: 16) {
                        Text("Günde kaç sayfa okumayı hedefliyorsun?")
                            .font(.subheadline)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.secondary)
                            .padding(.top, 8)

                        if tempGoal > 0 {
                            HStack(spacing: 20) {
                                Button {
                                    if tempGoal > 5 { tempGoal -= 5 } else { tempGoal = 0 }
                                } label: {
                                    Image(systemName: "minus.circle.fill")
                                        .font(.system(size: 36))
                                        .foregroundStyle(AppColors.primary)
                                }
                                .buttonStyle(.plain)

                                VStack(spacing: 2) {
                                    Text("\(tempGoal)")
                                        .font(AppTypography.literata(.bold, size: 44, relativeTo: .largeTitle))
                                        .monospacedDigit()
                                    Text("sayfa / gün")
                                        .font(AppTypography.caption)
                                        .foregroundStyle(AppColors.textSecondary)
                                }
                                .frame(minWidth: 120)

                                Button {
                                    tempGoal += 5
                                } label: {
                                    Image(systemName: "plus.circle.fill")
                                        .font(.system(size: 36))
                                        .foregroundStyle(AppColors.primary)
                                }
                                .buttonStyle(.plain)
                            }
                        } else {
                            VStack(spacing: 8) {
                                Text("Kapalı")
                                    .font(.system(size: 36, weight: .bold, design: .rounded))
                                    .foregroundStyle(AppColors.textSecondary)
                                Text("Günlük sayfa takibi devre dışı")
                                    .font(AppTypography.caption)
                                    .foregroundStyle(AppColors.textTertiary)
                            }
                            .frame(minWidth: 120)
                            .padding(.vertical, 8)
                        }

                        // Presets
                        ViewThatFits(in: .horizontal) {
                            HStack(spacing: 8) {
                                ForEach(presets, id: \.self) { preset in
                                    presetButton(preset)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .center)

                            VStack(spacing: 8) {
                                HStack(spacing: 8) {
                                    ForEach(presets.prefix(3), id: \.self) { preset in
                                        presetButton(preset)
                                    }
                                }
                                HStack(spacing: 8) {
                                    ForEach(presets.suffix(from: 3), id: \.self) { preset in
                                        presetButton(preset)
                                    }
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .center)
                        }
                        .frame(maxWidth: .infinity, alignment: .center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                }
            }
            .navigationTitle("Günlük Hedefi Düzenle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("İptal") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") {
                        dailyGoal = tempGoal
                        dismiss()
                    }
                    .fontWeight(.bold)
                }
            }
            .onAppear {
                tempGoal = dailyGoal
            }
        }
    }

    private func presetButton(_ preset: Int) -> some View {
        Button {
            tempGoal = preset
            HapticManager.selection()
        } label: {
            Text(preset == 0 ? "Kapalı" : "\(preset)")
                .font(AppTypography.caption)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .frame(minHeight: 44)
                .background(tempGoal == preset ? AppColors.primaryFill : AppColors.surface)
                .foregroundStyle(tempGoal == preset ? AppColors.onPrimaryFill : AppColors.textSecondary)
                .clipShape(Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
