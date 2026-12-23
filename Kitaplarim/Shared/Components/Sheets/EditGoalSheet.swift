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

    public init(yearlyGoal: Binding<Int>, year: Int) {
        self._yearlyGoal = yearlyGoal
        self.year = year
    }

    public var body: some View {
        GoalStepperSheet(
            title: "Okuma Hedefini Düzenle",
            prompt: "\(String(year)) yılı için kaç kitap okumayı hedefliyorsun?",
            unitLabel: "kitap / yıl",
            step: 1,
            range: 1...300,
            presets: [12, 24, 36, 52],
            canDisable: false,
            value: $yearlyGoal
        )
    }
}
