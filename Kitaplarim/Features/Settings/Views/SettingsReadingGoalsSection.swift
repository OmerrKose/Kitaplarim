//
//  SettingsReadingGoalsSection.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.10.2026.
//

import SwiftUI

struct SettingsReadingGoalsSection: View {
    @AppStorage("dailyPageGoal") private var dailyPageGoal: Int = 0
    @AppStorage(ReminderDefaultsKey.enabled) private var dailyReminderEnabled: Bool = false
    @AppStorage(ReminderDefaultsKey.hour) private var dailyReminderHour: Int = 20
    @AppStorage(ReminderDefaultsKey.minute) private var dailyReminderMinute: Int = 0
    @AppStorage(ReminderDefaultsKey.weekdays) private var dailyReminderWeekdaysRaw: Int = ReminderWeekday.all.rawValue

    private var reminderWeekdays: ReminderWeekday {
        get {
            let val = dailyReminderWeekdaysRaw
            return val == 0 ? .all : ReminderWeekday(rawValue: val)
        }
        nonmutating set {
            dailyReminderWeekdaysRaw = newValue.rawValue
        }
    }

    @Environment(\.scenePhase) private var scenePhase
    @State private var showPermissionAlert: Bool = false
    @State private var isPermissionDenied: Bool = false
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
                            minute: newMinute,
                            weekdays: reminderWeekdays
                        )
                    }
                }
            }
        )
    }

    private var reminderToggleBinding: Binding<Bool> {
        Binding(
            get: {
                if isPermissionDenied {
                    return false
                }
                return dailyReminderEnabled
            },
            set: { enabled in
                if enabled {
                    Task { @MainActor in
                        let result = await NotificationScheduler.shared.checkAndRequestPermission()
                        switch result {
                        case .granted:
                            isPermissionDenied = false
                            dailyReminderEnabled = true
                            await NotificationScheduler.shared.scheduleDailyReminder(
                                hour: dailyReminderHour,
                                minute: dailyReminderMinute,
                                weekdays: reminderWeekdays
                            )
                        case .denied:
                            dailyReminderEnabled = false
                            isPermissionDenied = true
                            showPermissionAlert = true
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
                                    .background(dailyPageGoal == preset ? AppColors.primaryFill : AppColors.surface)
                                    .foregroundStyle(dailyPageGoal == preset ? AppColors.onPrimaryFill : AppColors.textSecondary)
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
                        .foregroundStyle(AppColors.primary)
                        .frame(width: 28)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Günlük Hatırlatıcı")
                            .fontWeight(.medium)
                            .foregroundStyle(AppColors.textPrimary)
                        Text(dailyReminderEnabled ? reminderWeekdays.summaryText(hour: dailyReminderHour, minute: dailyReminderMinute) : "Seriyi korumak için günlük bildirim")
                            .font(.caption)
                            .foregroundStyle(AppColors.textSecondary)
                        if isPermissionDenied {
                            Text("Bildirim izni kapalı — Ayarlar'dan aç")
                                .font(.caption2)
                                .foregroundStyle(.red)
                        }
                    }
                }
            }
            .accessibilityLabel("Günlük hatırlatıcı bildirimi")

            if dailyReminderEnabled && !isPermissionDenied {
                DatePicker(
                    "Hatırlatma Saati",
                    selection: reminderDateBinding,
                    displayedComponents: .hourAndMinute
                )
                .accessibilityLabel("Hatırlatma zamanı")

                VStack(alignment: .leading, spacing: AppSpacing.sm) {
                    HStack {
                        Text("Hatırlatma Günleri")
                            .font(AppTypography.subheadline)
                            .foregroundStyle(AppColors.textSecondary)
                        Spacer()
                        Text(reminderWeekdays.summaryText(hour: dailyReminderHour, minute: dailyReminderMinute))
                            .font(AppTypography.captionBold)
                            .foregroundStyle(AppColors.primary)
                    }

                    HStack(spacing: 6) {
                        ForEach(ReminderWeekday.allCases, id: \.rawValue) { day in
                            let isSelected = reminderWeekdays.contains(day)
                            Button {
                                toggleWeekday(day)
                            } label: {
                                Text(day.shortName)
                                    .font(AppTypography.captionSmall)
                                    .fontWeight(isSelected ? .bold : .medium)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 7)
                                    .background(isSelected ? AppColors.primaryFill : AppColors.surface)
                                    .foregroundStyle(isSelected ? AppColors.onPrimaryFill : AppColors.textPrimary)
                                    .clipShape(RoundedRectangle(cornerRadius: AppRadius.field, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: AppRadius.field, style: .continuous)
                                            .stroke(isSelected ? Color.clear : AppColors.border, lineWidth: 1)
                                    )
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(day.fullName)
                            .accessibilityAddTraits(isSelected ? [.isSelected] : [])
                        }
                    }

                    HStack(spacing: AppSpacing.xs) {
                        Button {
                            setEveryDay()
                        } label: {
                            HStack(spacing: 4) {
                                if reminderWeekdays == .all {
                                     Image(systemName: "checkmark")
                                         .font(.system(size: 10, weight: .bold))
                                 }
                                 Text("Her gün")
                                     .font(AppTypography.captionSmall)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(reminderWeekdays == .all ? AppColors.primaryFill : AppColors.surface)
                            .foregroundStyle(reminderWeekdays == .all ? AppColors.onPrimaryFill : AppColors.textSecondary)
                            .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)

                        Spacer()
                    }
                }
                .padding(.vertical, 4)
            }
        } header: {
            Text("Okuma Hedefleri & Hatırlatıcı")
        } footer: {
            Text("Belirlediğiniz günlük sayfa hedefine göre ilerlemeniz takip edilir. Henüz okuma yapmadığınız günlerde serinizi korumanız için akşam saatinde nazik bir hatırlatma gönderilir.")
                .font(.caption)
                .foregroundStyle(AppColors.textSecondary)
        }
        .onAppear {
            checkPermissionStatus()
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                checkPermissionStatus()
            }
        }
        .alert("Bildirimler kapalı", isPresented: $showPermissionAlert) {
            Button("Ayarlar'ı Aç") {
                if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            Button("Vazgeç", role: .cancel) { }
        } message: {
            Text("Hatırlatma için Ayarlar > Kitaplarım > Bildirimler'den izin verebilirsin.")
        }
    }

    private func checkPermissionStatus() {
        Task { @MainActor in
            let center = UNUserNotificationCenter.current()
            let settings = await center.notificationSettings()
            switch settings.authorizationStatus {
            case .denied:
                isPermissionDenied = true
                if dailyReminderEnabled {
                    dailyReminderEnabled = false
                }
            case .authorized, .provisional, .ephemeral:
                isPermissionDenied = false
            case .notDetermined:
                isPermissionDenied = false
            @unknown default:
                break
            }
        }
    }

    private func toggleWeekday(_ day: ReminderWeekday) {
        var current = reminderWeekdays
        if current.contains(day) {
            let remaining = current.subtracting(day)
            guard !remaining.isEmpty else {
                HapticManager.notification(.warning)
                return
            }
            current = remaining
        } else {
            current.insert(day)
        }
        HapticManager.selection()
        reminderWeekdays = current
        rescheduleReminder()
    }

    private func setEveryDay() {
        HapticManager.selection()
        reminderWeekdays = .all
        rescheduleReminder()
    }

    private func rescheduleReminder() {
        guard dailyReminderEnabled else { return }
        Task { @MainActor in
            await NotificationScheduler.shared.scheduleDailyReminder(
                hour: dailyReminderHour,
                minute: dailyReminderMinute,
                weekdays: reminderWeekdays
            )
        }
    }
}
