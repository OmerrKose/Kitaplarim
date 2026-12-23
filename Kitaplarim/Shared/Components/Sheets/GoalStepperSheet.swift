//
//  GoalStepperSheet.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 23.12.2026.
//

import SwiftUI

/// Half-screen stepper sheet shared by daily page goal and yearly book goal editors.
public struct GoalStepperSheet: View {
    let title: String
    let prompt: String
    let unitLabel: String
    let disabledSubtitle: String?
    let step: Int
    let range: ClosedRange<Int>
    let presets: [Int]
    let canDisable: Bool
    @Binding var value: Int

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var tempValue: Int = 0

    public init(
        title: String,
        prompt: String,
        unitLabel: String,
        disabledSubtitle: String? = nil,
        step: Int,
        range: ClosedRange<Int>,
        presets: [Int],
        canDisable: Bool = false,
        value: Binding<Int>
    ) {
        self.title = title
        self.prompt = prompt
        self.unitLabel = unitLabel
        self.disabledSubtitle = disabledSubtitle
        self.step = step
        self.range = range
        self.presets = presets
        self.canDisable = canDisable
        self._value = value
    }

    private var canDecrement: Bool {
        canDisable ? tempValue > 0 : tempValue > range.lowerBound
    }

    private var canIncrement: Bool {
        tempValue < range.upperBound
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppSpacing.lg) {
                    Text(prompt)
                        .font(AppTypography.subheadline)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(AppColors.textSecondary)
                        .padding(.top, AppSpacing.sm)

                    // Value display with 44x44 stepper controls
                    HStack(spacing: AppSpacing.lg) {
                        Button {
                            decrement()
                        } label: {
                            Image(systemName: "minus")
                                .font(.title3.weight(.semibold))
                                .foregroundStyle(canDecrement ? AppColors.primary : AppColors.textTertiary)
                                .frame(width: 44, height: 44)
                                .background(AppColors.secondarySurface)
                                .clipShape(Circle())
                                .appCapsuleBorder()
                        }
                        .buttonStyle(.plain)
                        .disabled(!canDecrement)
                        .accessibilityLabel("Azalt")

                        VStack(spacing: 2) {
                            if canDisable && tempValue == 0 {
                                Text("Kapalı")
                                    .font(AppTypography.literata(.bold, size: 36, relativeTo: .largeTitle))
                                    .foregroundStyle(AppColors.textSecondary)
                                if let disabledSubtitle {
                                    Text(disabledSubtitle)
                                        .font(AppTypography.caption)
                                        .foregroundStyle(AppColors.textTertiary)
                                        .multilineTextAlignment(.center)
                                }
                            } else {
                                Text("\(tempValue)")
                                    .font(AppTypography.literata(.bold, size: 44, relativeTo: .largeTitle))
                                    .monospacedDigit()
                                    .foregroundStyle(AppColors.textPrimary)
                                    .contentTransition(reduceMotion ? .identity : .numericText(value: Double(tempValue)))
                                Text(unitLabel)
                                    .font(AppTypography.caption)
                                    .foregroundStyle(AppColors.textSecondary)
                            }
                        }
                        .frame(minWidth: 132)

                        Button {
                            increment()
                        } label: {
                            Image(systemName: "plus")
                                .font(.title3.weight(.semibold))
                                .foregroundStyle(canIncrement ? AppColors.primary : AppColors.textTertiary)
                                .frame(width: 44, height: 44)
                                .background(AppColors.secondarySurface)
                                .clipShape(Circle())
                                .appCapsuleBorder()
                        }
                        .buttonStyle(.plain)
                        .disabled(!canIncrement)
                        .accessibilityLabel("Artır")
                    }

                    // Preset pills
                    if !presets.isEmpty {
                        ViewThatFits(in: .horizontal) {
                            HStack(spacing: 8) {
                                ForEach(presets, id: \.self) { preset in
                                    presetButton(preset)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .center)

                            VStack(spacing: 8) {
                                let mid = (presets.count + 1) / 2
                                HStack(spacing: 8) {
                                    ForEach(Array(presets.prefix(mid)), id: \.self) { preset in
                                        presetButton(preset)
                                    }
                                }
                                HStack(spacing: 8) {
                                    ForEach(Array(presets.dropFirst(mid)), id: \.self) { preset in
                                        presetButton(preset)
                                    }
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .center)
                        }
                    }
                }
                .padding(.horizontal, AppSpacing.screenHorizontal)
                .padding(.vertical, AppSpacing.md)
            }
            .paperBackground()
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("İptal") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") {
                        value = tempValue
                        dismiss()
                    }
                    .fontWeight(.bold)
                }
            }
            .onAppear {
                tempValue = value
            }
        }
        .presentationDetents(dynamicTypeSize.isAccessibilitySize ? [.medium, .large] : [.medium])
        .presentationDragIndicator(.visible)
    }

    private func decrement() {
        let next: Int
        if canDisable {
            next = tempValue > step ? tempValue - step : 0
        } else {
            next = max(range.lowerBound, tempValue - step)
        }
        withAnimation(AppAnimation.adaptive(AppAnimation.press, reduceMotion: reduceMotion)) {
            tempValue = next
        }
        HapticManager.selection()
    }

    private func increment() {
        let next = min(range.upperBound, tempValue + step)
        withAnimation(AppAnimation.adaptive(AppAnimation.press, reduceMotion: reduceMotion)) {
            tempValue = next
        }
        HapticManager.selection()
    }

    private func presetButton(_ preset: Int) -> some View {
        let isSelected = tempValue == preset
        return Button {
            withAnimation(AppAnimation.adaptive(AppAnimation.press, reduceMotion: reduceMotion)) {
                tempValue = preset
            }
            HapticManager.selection()
        } label: {
            Text(canDisable && preset == 0 ? "Kapalı" : "\(preset)")
                .font(AppTypography.captionBold)
                .monospacedDigit()
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .frame(minHeight: 44)
                .background(isSelected ? AppColors.primaryFill : AppColors.card)
                .foregroundStyle(isSelected ? AppColors.onPrimaryFill : AppColors.textSecondary)
                .clipShape(Capsule())
                .appCapsuleBorder()
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
