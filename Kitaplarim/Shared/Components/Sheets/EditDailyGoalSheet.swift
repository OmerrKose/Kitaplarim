//
//  EditDailyGoalSheet.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI

public struct EditDailyGoalSheet: View {
    @Binding var dailyGoal: Int

    public init(dailyGoal: Binding<Int>) {
        self._dailyGoal = dailyGoal
    }

    public var body: some View {
        GoalStepperSheet(
            title: "Günlük Hedefi Düzenle",
            prompt: "Günde kaç sayfa okumayı hedefliyorsun?",
            unitLabel: "sayfa / gün",
            disabledSubtitle: "Günlük sayfa takibi devre dışı",
            step: 5,
            range: 0...500,
            presets: [0, 10, 20, 30, 50, 100],
            canDisable: true,
            value: $dailyGoal
        )
    }
}
