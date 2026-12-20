//
//  DailyReadingGoalCard.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI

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
        Group {
            if !progress.isGoalEnabled {
                // Compact single-line row when daily goal is off (T-26 A3)
                HStack(spacing: 10) {
                    Image(systemName: "flame.fill")
                        .symbolRenderingMode(.monochrome)
                        .foregroundStyle(AppColors.primary)
                        .font(.subheadline)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Günlük hedef kapalı")
                            .font(AppTypography.subheadlineBold)
                            .foregroundStyle(AppColors.textPrimary)
                        if streakResult.currentStreak > 0 {
                            Text("\(streakResult.currentStreak) gün seri · bugün \(todayPages) sayfa")
                                .font(AppTypography.caption)
                                .foregroundStyle(AppColors.textSecondary)
                        }
                    }

                    Spacer()

                    Button {
                        showingEditSheet = true
                    } label: {
                        Text("Aç")
                            .font(AppTypography.subheadlineBold)
                            .foregroundStyle(AppColors.primary)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 6)
                            .background(AppColors.primaryLight)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Günlük sayfa hedefini aç")
                }
                .appCardStyle()
            } else {
        VStack(spacing: AppSpacing.md) {
            // Header: Title, status & Edit button
            HStack {
                HStack(spacing: AppSpacing.xs) {
                    Image(systemName: "flame.fill")
                        .symbolRenderingMode(.monochrome)
                        .foregroundStyle(AppColors.primary)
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
                        .trim(from: 0, to: progress.fraction)
                        .stroke(
                            progress.isGoalAchieved ? AppColors.success : AppColors.primary,
                            style: StrokeStyle(lineWidth: 10, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .animation(AppAnimation.progressFill, value: progress.fraction)

                    VStack(spacing: 2) {
                        Text("\(todayPages)")
                            .font(AppTypography.literata(.bold, size: 28, relativeTo: .title))
                            .monospacedDigit()
                            .foregroundStyle(AppColors.textPrimary)
                        Text("/ \(dailyGoal) s.")
                            .font(AppTypography.captionSmall)
                            .foregroundStyle(AppColors.textSecondary)
                    }
                }
                .frame(width: 88, height: 88)
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Bugünkü okunan sayfa")
                .accessibilityValue("\(todayPages) / \(dailyGoal) sayfa")

                // Streak & Metric Rows
                VStack(alignment: .leading, spacing: 8) {
                    // Current Streak
                    HStack {
                        Image(systemName: "flame.fill")
                            .symbolRenderingMode(.monochrome)
                            .foregroundStyle(AppColors.primary)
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
                            .symbolRenderingMode(.monochrome)
                            .foregroundStyle(AppColors.primary)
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
                            Label("Bugün okundu", systemImage: "checkmark.circle.fill")
                                .font(AppTypography.captionSmall)
                                .foregroundStyle(AppColors.primary)
                        } else {
                            Label("Bugün henüz okunmadı", systemImage: "clock.arrow.circlepath")
                                .font(AppTypography.captionSmall)
                                .foregroundStyle(AppColors.textSecondary)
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
        .appCardSurface()
            }
        }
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
            RoundedRectangle(cornerRadius: AppRadius.xs, style: .continuous)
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
            return AppColors.secondarySurface
        }
    }
}
