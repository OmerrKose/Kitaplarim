//
//  SettingsReadingGoalsSection.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.10.2026.
//

import SwiftUI

struct SettingsReadingGoalsSection: View {
    @AppStorage("dailyPageGoal") private var dailyPageGoal: Int = 0
    @AppStorage("dailyReminderEnabled") private var dailyReminderEnabled: Bool = false
    @AppStorage("dailyReminderHour") private var dailyReminderHour: Int = 20
    @AppStorage("dailyReminderMinute") private var dailyReminderMinute: Int = 0

    private var reminderDateBinding: Binding<Date> {
        Binding(
            get: {
                var comps = DateComponents()
                comps.hour = dailyReminderHour
                comps.minute = dailyReminderMinute
                return Calendar.current.date(from: comps) ?? Date()
            },
            set: { newDate in
                let comps = Calendar.current.dateComponents([.hour, .minute], from: newDate)
                let newHour = comps.hour ?? 20
                let newMinute = comps.minute ?? 0
                dailyReminderHour = newHour
                dailyReminderMinute = newMinute
                if dailyReminderEnabled {
                    Task { @MainActor in
                        await NotificationScheduler.shared.scheduleDailyReminder(
                            hour: newHour,
                            minute: newMinute
                        )
                    }
                }
            }
        )
    }

    private var reminderToggleBinding: Binding<Bool> {
        Binding(
            get: { dailyReminderEnabled },
            set: { enabled in
                if enabled {
                    Task { @MainActor in
                        let granted = await NotificationScheduler.shared.requestAuthorizationIfNeeded()
                        if granted {
                            dailyReminderEnabled = true
                            await NotificationScheduler.shared.scheduleDailyReminder(
                                hour: dailyReminderHour,
                                minute: dailyReminderMinute
                            )
                        } else {
                            dailyReminderEnabled = false
                        }
                    }
                } else {
                    dailyReminderEnabled = false
                    NotificationScheduler.shared.cancelDailyReminder()
                }
            }
        )
    }

    private var isDailyGoalActive: Bool {
        dailyPageGoal > 0
    }

    private var goalToggleBinding: Binding<Bool> {
        Binding(
            get: { isDailyGoalActive },
            set: { enabled in
                if enabled {
                    dailyPageGoal = (dailyPageGoal > 0) ? dailyPageGoal : 20
                } else {
                    dailyPageGoal = 0
                }
            }
        )
    }

    private let goalPresets: [Int] = [10, 20, 30, 50]

    var body: some View {
        Section {
            // ─── Daily Page Goal Toggle & Stepper ───────────────────────────
            Toggle(isOn: goalToggleBinding) {
                HStack(spacing: AppSpacing.sm) {
                    Image(systemName: "flag.fill")
                        .foregroundStyle(AppColors.primary)
                        .frame(width: 28)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Günlük Sayfa Hedefi")
                            .fontWeight(.medium)
                            .foregroundStyle(AppColors.textPrimary)
                        Text(isDailyGoalActive ? "\(dailyPageGoal) sayfa / gün" : "Kapalı")
                            .font(.caption)
                            .foregroundStyle(AppColors.textSecondary)
                    }
                }
            }
            .accessibilityLabel("Günlük sayfa hedefi")
            .accessibilityValue(isDailyGoalActive ? "\(dailyPageGoal) sayfa" : "Kapalı")

            if isDailyGoalActive {
                VStack(alignment: .leading, spacing: AppSpacing.sm) {
                    Stepper(value: $dailyPageGoal, in: 5...500, step: 5) {
                        HStack {
                            Text("Hedef Sayfa:")
                                .font(AppTypography.subheadline)
                                .foregroundStyle(AppColors.textSecondary)
                            Spacer()
                            Text("\(dailyPageGoal) sayfa")
                                .font(AppTypography.subheadlineBold)
                                .foregroundStyle(AppColors.primary)
                        }
                    }
                    .accessibilityLabel("Hedef sayfa sayısı")
                    .accessibilityValue("\(dailyPageGoal) sayfa")

                    // Presets
                    HStack(spacing: AppSpacing.xs) {
                        ForEach(goalPresets, id: \.self) { preset in
                            Button {
                                dailyPageGoal = preset
                                HapticManager.selection()
                            } label: {
                                Text("\(preset) s.")
                                    .font(AppTypography.captionSmall)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 4)
                                    .background(dailyPageGoal == preset ? AppColors.primary : AppColors.surface)
                                    .foregroundStyle(dailyPageGoal == preset ? .white : AppColors.textSecondary)
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.vertical, 4)
            }

            // ─── Daily Reading Reminder Toggle & Time Picker ───────────────
            Toggle(isOn: reminderToggleBinding) {
                HStack(spacing: AppSpacing.sm) {
                    Image(systemName: "bell.fill")
                        .foregroundStyle(.orange)
                        .frame(width: 28)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Günlük Hatırlatıcı")
                            .fontWeight(.medium)
                            .foregroundStyle(AppColors.textPrimary)
                        Text("Seriyi korumak için günlük bildirim")
                            .font(.caption)
                            .foregroundStyle(AppColors.textSecondary)
                    }
                }
            }
            .accessibilityLabel("Günlük hatırlatıcı bildirimi")

            if dailyReminderEnabled {
                DatePicker(
                    "Hatırlatma Saati",
                    selection: reminderDateBinding,
                    displayedComponents: .hourAndMinute
                )
                .accessibilityLabel("Hatırlatma zamanı")
            }
        } header: {
            Text("Okuma Hedefleri & Hatırlatıcı")
        } footer: {
            Text("Belirlediğiniz günlük sayfa hedefine göre ilerlemeniz takip edilir. Henüz okuma yapmadığınız günlerde serinizi korumanız için akşam saatinde nazik bir hatırlatma gönderilir.")
                .font(.caption)
                .foregroundStyle(AppColors.textSecondary)
        }
    }
}
