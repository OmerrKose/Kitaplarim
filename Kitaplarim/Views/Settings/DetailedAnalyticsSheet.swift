//
//  DetailedAnalyticsSheet.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 28.08.2026.
//

import SwiftUI

struct DetailedAnalyticsSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ReadingGoalsDashboardView(isSheet: true)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Kapat") {
                            dismiss()
                        }
                    }
                }
        }
        .logViewAppearance("DetailedAnalyticsSheet")
    }
}
