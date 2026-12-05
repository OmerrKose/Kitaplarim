//
//  MonthlyReadingChartSection.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI
import Charts

enum DashboardChartMetric: String, CaseIterable, Identifiable {
    case books = "Kitap Sayısı"
    case pages = "Okunan Sayfa"
    var id: String { rawValue }
}

struct MonthlyReadingChartSection: View {
    let selectedYear: Int
    let monthlyCounts: [MonthlyReadingCount]
    let monthlyPageCounts: [MonthlyPageCount]

    @State private var chartMetric: DashboardChartMetric = .books

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Aylık Okuma")
                    .font(AppTypography.cardTitle)
                    .foregroundStyle(AppColors.primaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Text("\(String(selectedYear)) Yılı Aktivitesi")
                    .font(.caption)
                    .foregroundStyle(AppColors.secondaryText)
            }

            HStack(spacing: 8) {
                ForEach(DashboardChartMetric.allCases) { metric in
                    FilterChip(
                        title: metric.rawValue,
                        isSelected: chartMetric == metric
                    ) {
                        guard chartMetric != metric else { return }
                        chartMetric = metric
                        HapticManager.selection()
                    }
                }
            }

            Group {
                if chartMetric == .books {
                    monthlyBooksChart
                } else {
                    monthlyPagesChart
                }
            }
            .frame(height: 260)
            .padding(.vertical, 4)
            .chartYAxis {
                AxisMarks(position: .leading)
            }
            .chartXAxis {
                AxisMarks { _ in
                    AxisValueLabel()
                        .font(.caption2)
                }
            }
        }
        .appCardStyle()
    }

    @ViewBuilder
    private var monthlyBooksChart: some View {
        Chart(monthlyCounts) { item in
            BarMark(
                x: .value("Ay", item.monthName),
                y: .value("Kitap Sayısı", item.count)
            )
            .foregroundStyle(AppColors.primary.gradient)
            .cornerRadius(6)
        }
    }

    @ViewBuilder
    private var monthlyPagesChart: some View {
        Chart(monthlyPageCounts) { item in
            BarMark(
                x: .value("Ay", item.monthName),
                y: .value("Okunan Sayfa", item.pages)
            )
            .foregroundStyle(AppColors.primary.gradient)
            .cornerRadius(6)
        }
    }
}
