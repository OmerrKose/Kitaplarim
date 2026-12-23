//
//  BadgesGridSection.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.02.2026.
//

import SwiftUI

struct BadgesGridSection: View {
    let badges: [Badge]
    @State private var selectedBadge: Badge?

    private var unlockedCount: Int {
        badges.filter { $0.isUnlocked }.count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            // Section Header
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Başarım Rozetleri")
                        .font(AppTypography.cardTitle)
                        .foregroundStyle(AppColors.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                    Text("\(unlockedCount) / \(badges.count) Rozet Açıldı")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "trophy.fill")
                    .font(.title2)
                    .foregroundStyle(AppColors.brass)
            }

            // Grid of Badges
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                ForEach(badges) { badge in
                    BadgeItemCell(badge: badge) {
                        selectedBadge = badge
                    }
                }
            }
        }
        .padding(AppSpacing.md)
        .appCardSurface()
        .sheet(item: $selectedBadge) { badge in
            BadgeDetailSheet(badge: badge)
                .appColorScheme()
        }
    }
}

// MARK: - Badge Item Cell

struct BadgeItemCell: View {
    let badge: Badge
    let onTap: () -> Void

    @ScaledMetric(relativeTo: .title3) private var badgeIconSize: CGFloat = 22
    @ScaledMetric(relativeTo: .caption2) private var lockIconSize: CGFloat = 9
    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 8) {
                ZStack {
                    Circle()
                        .fill(badge.isUnlocked ? AppColors.primary.opacity(0.12) : AppColors.secondarySurface)
                        .frame(width: 56, height: 56)
                        .overlay(
                            Circle()
                                .stroke(badge.isUnlocked ? AppColors.primary : AppColors.border, style: StrokeStyle(lineWidth: 1.5, dash: badge.isUnlocked ? [] : [4, 3]))
                        )

                    Image(systemName: badge.iconName)
                        .font(.system(size: badgeIconSize, weight: .medium))
                        .foregroundStyle(badge.isUnlocked ? AppColors.primary : AppColors.textTertiary)

                    if !badge.isUnlocked {
                        Image(systemName: "lock.fill")
                            .font(.system(size: lockIconSize, weight: .bold))
                            .foregroundStyle(AppColors.textSecondary)
                            .padding(3)
                            .background(Circle().fill(AppColors.surface))
                            .overlay(Circle().stroke(AppColors.border, lineWidth: 0.5))
                            .offset(x: 18, y: 18)
                    }
                }

                Text(badge.title)
                    .font(.caption.bold())
                    .foregroundStyle(badge.isUnlocked ? .primary : .secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)

                if badge.isUnlocked {
                    Text(badge.unlockedAt.map { BadgeDateFormatter.short($0) } ?? "Kazanıldı")
                        .font(AppTypography.captionSmall)
                        .foregroundStyle(AppColors.textSecondary)
                        .lineLimit(1)
                } else {
                    Text(badge.description)
                        .font(AppTypography.captionSmall)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                        .frame(minHeight: 24, alignment: .top)

                    ProgressView(value: badge.progressFraction)
                        .tint(AppColors.brass)
                        .scaleEffect(y: 0.6, anchor: .center)
                        .padding(.horizontal, 4)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Badge Detail Sheet

struct BadgeDetailSheet: View {
    let badge: Badge
    @Environment(\.dismiss) private var dismiss
    @ScaledMetric(relativeTo: .largeTitle) private var detailIconSize: CGFloat = 44
    var body: some View {
        NavigationStack {
            VStack(spacing: AppSpacing.lg) {
                Spacer()

                ZStack {
                    Circle()
                        .fill(
                            badge.isUnlocked
                                ? LinearGradient(colors: [AppColors.brass.opacity(0.75), AppColors.brass], startPoint: .topLeading, endPoint: .bottomTrailing)
                                : LinearGradient(colors: [AppColors.secondarySurface, AppColors.border], startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                        .frame(width: 100, height: 100)
                        .shadow(color: badge.isUnlocked ? AppColors.brass.opacity(0.4) : .clear, radius: 12, x: 0, y: 6)

                    Image(systemName: badge.iconName)
                        .font(.system(size: detailIconSize, weight: .bold))
                        .foregroundStyle(badge.isUnlocked ? .white : Color(.systemGray))
                }

                VStack(spacing: 6) {
                    Text(badge.title)
                        .font(AppTypography.display)
                        .foregroundStyle(AppColors.textPrimary)

                    Text(badge.category.title)
                        .font(AppTypography.captionBold)
                        .foregroundStyle(AppColors.primary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(AppColors.primaryLight)
                        .clipShape(Capsule())
                }

                Text(badge.description)
                    .font(.body)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 24)

                if badge.isUnlocked, let unlockedAt = badge.unlockedAt {
                    Text(BadgeDateFormatter.unlockedLabel(for: unlockedAt))
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textSecondary)
                }

                VStack(spacing: 8) {
                    HStack {
                        Text("İlerleme:")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(badge.currentProgress) / \(badge.targetProgress)")
                            .font(.subheadline.bold())
                    }

                    ProgressView(value: badge.progressFraction)
                        .tint(badge.isUnlocked ? AppColors.brass : AppColors.primary)
                }
                .padding()
                .background(RoundedRectangle(cornerRadius: AppRadius.md, style: .continuous).fill(AppColors.secondarySurface))
                .padding(.horizontal, 24)

                Spacer()
            }
            .navigationTitle("Başarım Detayı")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Tamam") { dismiss() }
                }
            }
        }
            .paperBackground()
        .presentationDetents([.medium])
    }
}

private enum BadgeDateFormatter {
    private static let shortFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "tr_TR")
        f.dateFormat = "d MMM yyyy"
        return f
    }()

    private static let longFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "tr_TR")
        f.dateFormat = "d MMMM yyyy"
        return f
    }()

    static func short(_ date: Date) -> String {
        shortFormatter.string(from: date)
    }

    static func unlockedLabel(for date: Date) -> String {
        let year = Calendar.current.component(.year, from: date)
        let suffix: String
        switch year % 10 {
        case 3, 4, 5: suffix = "'te"
        case 6, 9, 0: suffix = "'da"
        default: suffix = "'de"
        }
        return "\(longFormatter.string(from: date))\(suffix) açıldı"
    }
}
