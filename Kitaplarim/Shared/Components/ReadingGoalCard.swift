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
                        .font(AppTypography.cardTitle)
                        .foregroundStyle(AppColors.primaryText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                    Text(statusText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Button {
                    showingEditSheet = true
                } label: {
                    Label("Düzenle", systemImage: "pencil")
                        .font(AppTypography.subheadlineBold)
                        .foregroundStyle(AppColors.primary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(AppColors.primaryLight)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }

            // Main Progress Section: Ring + Stat Counter
            HStack(spacing: AppSpacing.lg) {
                // Animated Circular Progress Ring
                ZStack {
                    Circle()
                        .stroke(AppColors.primaryLight, lineWidth: 10)
                    Circle()
                        .trim(from: 0, to: progressFraction)
                        .stroke(
                            AppColors.primary,
                            style: StrokeStyle(lineWidth: 10, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .animation(.spring(response: 0.8, dampingFraction: 0.7), value: progressFraction)

                    VStack(spacing: 2) {
                        Text(percentageText)
                            .font(.system(.title, design: .serif).bold())
                            .foregroundStyle(AppColors.textPrimary)
                        Text("\(currentFinished)/\(yearlyGoal)")
                            .font(AppTypography.captionSmall)
                            .foregroundStyle(AppColors.textSecondary)
                    }
                }
                .frame(width: 88, height: 88)

                // Detail Metrics Breakdown
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(AppColors.success)
                        Text("Okunan:")
                            .font(AppTypography.subheadline)
                            .foregroundStyle(AppColors.textSecondary)
                        Spacer()
                        Text("\(currentFinished) kitap")
                            .font(AppTypography.subheadlineBold)
                    }

                    HStack {
                        Image(systemName: "target")
                            .foregroundStyle(AppColors.primary)
                        Text("Hedef:")
                            .font(AppTypography.subheadline)
                            .foregroundStyle(AppColors.textSecondary)
                        Spacer()
                        Text("\(yearlyGoal) kitap")
                            .font(AppTypography.subheadlineBold)
                    }

                    HStack {
                        Image(systemName: "flag.checkered")
                            .foregroundStyle(AppColors.warning)
                        Text("Kalan:")
                            .font(AppTypography.subheadline)
                            .foregroundStyle(AppColors.textSecondary)
                        Spacer()
                        Text("\(max(0, yearlyGoal - currentFinished)) kitap")
                            .font(AppTypography.subheadlineBold)
                    }
                }
            }
        }
        .padding(AppSpacing.md)
        .background(AppColors.card)
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
        .appSubtleBorder(radius: AppRadius.card)
        .appShadow(AppShadow.subtle)
        .sheet(isPresented: $showingEditSheet) {
            EditGoalSheet(yearlyGoal: $yearlyGoal, year: currentYear)
                .appColorScheme()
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
                                    .foregroundStyle(AppColors.primary)
                            }
                            .buttonStyle(.plain)

                            Text("\(tempGoal)")
                                .font(.system(size: 44, weight: .bold, design: .serif))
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

// MARK: - Daily Reading Goal & Streak Card

public struct DailyReadingGoalCard: View {
    let todayPages: Int
    @Binding var dailyGoal: Int
    let streakResult: StreakResult
    let last7Days: [DailyPageBarItem]

    @State private var showingEditSheet = false

    private var progress: DailyGoalProgress {
        DailyGoalCalculator.calculateProgress(todayPages: todayPages, goal: dailyGoal)
    }

    private var maxPagesInLast7Days: Int {
        let maxRecorded = last7Days.map { $0.pages }.max() ?? 0
        return max(maxRecorded, dailyGoal, 20)
    }

    public init(
        todayPages: Int,
        dailyGoal: Binding<Int>,
        streakResult: StreakResult,
        last7Days: [DailyPageBarItem]
    ) {
        self.todayPages = todayPages
        self._dailyGoal = dailyGoal
        self.streakResult = streakResult
        self.last7Days = last7Days
    }

    public var body: some View {
        VStack(spacing: AppSpacing.md) {
            // Header: Title, status & Edit button
            HStack {
                HStack(spacing: AppSpacing.xs) {
                    Image(systemName: "flame.fill")
                        .foregroundStyle(.orange)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Günlük Hedef & Seri")
                            .font(AppTypography.cardTitle)
                            .foregroundStyle(AppColors.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                        Text(headerSubtitle)
                            .font(.caption)
                            .foregroundStyle(AppColors.textSecondary)
                    }
                }

                Spacer()

                Button {
                    showingEditSheet = true
                } label: {
                    Label("Hedef", systemImage: "pencil")
                        .font(AppTypography.subheadlineBold)
                        .foregroundStyle(AppColors.primary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(AppColors.primaryLight)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Günlük sayfa hedefini düzenle")
            }

            // Main Progress Section: Ring + Streak Counters
            HStack(spacing: AppSpacing.lg) {
                // Circular Progress Ring
                ZStack {
                    Circle()
                        .stroke(AppColors.primaryLight, lineWidth: 10)
                    Circle()
                        .trim(from: 0, to: progress.isGoalEnabled ? progress.fraction : (todayPages > 0 ? 1.0 : 0))
                        .stroke(
                            progress.isGoalAchieved ? AppColors.success : AppColors.primary,
                            style: StrokeStyle(lineWidth: 10, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .animation(.spring(response: 0.8, dampingFraction: 0.7), value: progress.fraction)

                    VStack(spacing: 2) {
                        Text("\(todayPages)")
                            .font(.system(.title, design: .serif).bold())
                            .foregroundStyle(AppColors.textPrimary)
                        Text(progress.isGoalEnabled ? "/ \(dailyGoal) s." : "sayfa")
                            .font(AppTypography.captionSmall)
                            .foregroundStyle(AppColors.textSecondary)
                    }
                }
                .frame(width: 88, height: 88)
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Bugünkü okunan sayfa")
                .accessibilityValue(progress.isGoalEnabled ? "\(todayPages) / \(dailyGoal) sayfa" : "\(todayPages) sayfa")

                // Streak & Metric Rows
                VStack(alignment: .leading, spacing: 8) {
                    // Current Streak
                    HStack {
                        Image(systemName: "flame.fill")
                            .foregroundStyle(.orange)
                        Text("Mevcut:")
                            .font(AppTypography.subheadline)
                            .foregroundStyle(AppColors.textSecondary)
                        Spacer()
                        Text("\(streakResult.currentStreak) gün")
                            .font(AppTypography.subheadlineBold)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("Mevcut seri")
                    .accessibilityValue("\(streakResult.currentStreak) gün")

                    // Longest Streak
                    HStack {
                        Image(systemName: "trophy.fill")
                            .foregroundStyle(.yellow)
                        Text("En Uzun:")
                            .font(AppTypography.subheadline)
                            .foregroundStyle(AppColors.textSecondary)
                        Spacer()
                        Text("\(streakResult.longestStreak) gün")
                            .font(AppTypography.subheadlineBold)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("En uzun seri")
                    .accessibilityValue("\(streakResult.longestStreak) gün")

                    // Today's Status Badge
                    HStack {
                        if streakResult.isStreakActiveToday {
                            Label("Bugün okundu ✓", systemImage: "checkmark.circle.fill")
                                .font(AppTypography.captionSmall)
                                .foregroundStyle(AppColors.success)
                        } else {
                            Label("Bugün henüz okunmadı", systemImage: "clock.arrow.circlepath")
                                .font(AppTypography.captionSmall)
                                .foregroundStyle(.orange)
                        }
                        Spacer()
                    }
                }
            }

            // Mini Bars: Last 7 Days Reading Activity
            if !last7Days.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Divider()
                        .padding(.vertical, 2)

                    Text("Son 7 Günlük Okuma")
                        .font(AppTypography.captionSmall)
                        .foregroundStyle(AppColors.textSecondary)

                    HStack(alignment: .bottom, spacing: 6) {
                        ForEach(last7Days) { item in
                            miniBarColumn(item: item)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 76)
                }
            }
        }
        .padding(AppSpacing.md)
        .background(AppColors.card)
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
        .appSubtleBorder(radius: AppRadius.card)
        .appShadow(AppShadow.subtle)
        .sheet(isPresented: $showingEditSheet) {
            EditDailyGoalSheet(dailyGoal: $dailyGoal)
                .appColorScheme()
        }
    }

    private var headerSubtitle: String {
        if progress.isGoalEnabled {
            if progress.isGoalAchieved {
                return "Bugünkü hedef tamamlandı! 🎉"
            } else {
                return "Kalan: \(progress.remainingPages) sayfa (% \(progress.percentage))"
            }
        } else {
            return "Günlük hedef kapalı"
        }
    }

    @ViewBuilder
    private func miniBarColumn(item: DailyPageBarItem) -> some View {
        let barHeight: CGFloat = {
            guard maxPagesInLast7Days > 0, item.pages > 0 else { return 4 }
            let fraction = CGFloat(item.pages) / CGFloat(maxPagesInLast7Days)
            return max(6, min(44, fraction * 44))
        }()

        VStack(spacing: 3) {
            // Pages text
            Text(item.pages > 0 ? "\(item.pages)" : "0")
                .font(.system(size: 10, weight: item.isToday ? .bold : .regular))
                .foregroundStyle(item.isToday ? AppColors.primary : AppColors.textSecondary)

            // Bar
            RoundedRectangle(cornerRadius: 3)
                .fill(barFillColor(for: item))
                .frame(height: barHeight)
                .frame(maxWidth: .infinity)

            // Day Label
            Text(item.dayLabel)
                .font(.system(size: 10, weight: item.isToday ? .bold : .regular))
                .foregroundStyle(item.isToday ? AppColors.primary : AppColors.textTertiary)

            // Today indicator dot
            Circle()
                .fill(item.isToday ? AppColors.primary : Color.clear)
                .frame(width: 4, height: 4)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(item.dayLabel): \(item.pages) sayfa")
    }

    private func barFillColor(for item: DailyPageBarItem) -> Color {
        if item.isGoalMet {
            return AppColors.success
        } else if item.pages > 0 {
            return AppColors.primary
        } else {
            return AppColors.tertiaryFill
        }
    }
}

// MARK: - Edit Daily Goal Sheet

struct EditDailyGoalSheet: View {
    @Binding var dailyGoal: Int
    @Environment(\.dismiss) private var dismiss
    @State private var tempGoal: Int = 20

    private let presets: [Int] = [0, 10, 20, 30, 50, 100]

    var body: some View {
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
                                        .font(.system(size: 44, weight: .bold, design: .serif))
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

