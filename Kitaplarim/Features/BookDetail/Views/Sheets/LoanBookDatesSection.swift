//
//  LoanBookDatesSection.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 09.11.2026.
//

import SwiftUI

struct LoanBookDatesSection: View {
    @Binding var loanDate: Date
    @Binding var hasDueDate: Bool
    @Binding var dueDate: Date
    @Binding var enableReminder: Bool
    @Binding var showPermissionAlert: Bool

    /// Toggle binding that requests notification permission before enabling the reminder.
    private var reminderToggleBinding: Binding<Bool> {
        Binding(
            get: { enableReminder },
            set: { enabled in
                if enabled {
                    Task { @MainActor in
                        let result = await NotificationScheduler.shared.checkAndRequestPermission()
                        switch result {
                        case .granted:
                            enableReminder = true
                        case .denied:
                            enableReminder = false
                            showPermissionAlert = true
                        }
                    }
                } else {
                    enableReminder = false
                }
            }
        )
    }

    var body: some View {
        Section(header: Text("Tarih Bilgileri")) {
            DatePicker(
                "Ödünç Tarihi",
                selection: $loanDate,
                in: ...Date(),
                displayedComponents: [.date]
            )

            Toggle("Teslim Tarihi Belirle", isOn: $hasDueDate.animation(.spring(response: 0.3)))

            if hasDueDate {
                DatePicker(
                    "Teslim Tarihi",
                    selection: $dueDate,
                    in: loanDate...,
                    displayedComponents: [.date]
                )

                Toggle("Teslim Günü Hatırlatıcı Kur", isOn: reminderToggleBinding)
                    .accessibilityHint("Teslim gününde yerel bildirim gönderir")
            }
        }
    }
}
