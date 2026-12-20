//
//  EditGoalSheet.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI

public struct EditGoalSheet: View {
    @Binding var yearlyGoal: Int
    let year: Int
    @Environment(\.dismiss) private var dismiss
    @State private var tempGoal: Int = 12

    public init(yearlyGoal: Binding<Int>, year: Int) {
        self._yearlyGoal = yearlyGoal
        self.year = year
    }

    public var body: some View {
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
                                .font(AppTypography.literata(.bold, size: 44, relativeTo: .largeTitle))
                                .monospacedDigit()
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
