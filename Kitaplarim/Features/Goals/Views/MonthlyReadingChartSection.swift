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

enum DashboardChartStyle: String, CaseIterable, Identifiable {
    case bar = "Çubuk"
    case line = "Çizgi"
    var id: String { rawValue }
}

struct MonthlyReadingChartSection: View {
    let selectedYear: Int
    let monthlyCounts: [MonthlyReadingCount]
    let monthlyPageCounts: [MonthlyPageCount]

    @State private var chartMetric: DashboardChartMetric = .books
    @State private var chartStyle: DashboardChartStyle = .bar

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Aylık Okuma Grafiği")
                    .font(AppTypography.cardTitle)
                    .foregroundStyle(AppColors.primaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Text("\(String(selectedYear)) Yılı Aktivitesi")
                    .font(.caption)
                    .foregroundStyle(AppColors.secondaryText)
            }

            // Metric & Style Selector Controls
            HStack(spacing: 10) {
                Picker("Metrik", selection: $chartMetric) {
                    ForEach(DashboardChartMetric.allCases) { m in
                        Text(m.rawValue).tag(m)
                    }
                }
                .pickerStyle(.segmented)

                Picker("Stil", selection: $chartStyle) {
                    ForEach(DashboardChartStyle.allCases) { s in
                        Text(s.rawValue).tag(s)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 140)
            }

            // Chart
            Group {
                if chartMetric == .books {
                    monthlyBooksChart
                } else {
                    monthlyPagesChart
                }
            }
            .frame(height: 200)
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
            if chartStyle == .bar {
                BarMark(
                    x: .value("Ay", item.monthName),
                    y: .value("Kitap Sayısı", item.count)
                )
                .foregroundStyle(AppColors.primary.gradient)
                .cornerRadius(6)
            } else {
                AreaMark(
                    x: .value("Ay", item.monthName),
                    y: .value("Kitap Sayısı", item.count)
                )
                .foregroundStyle(
                    LinearGradient(
                        colors: [AppColors.primary.opacity(0.25), Color.clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                LineMark(
                    x: .value("Ay", item.monthName),
                    y: .value("Kitap Sayısı", item.count)
                )
                .foregroundStyle(AppColors.primary)
                .lineStyle(StrokeStyle(lineWidth: 2.5))
                PointMark(
                    x: .value("Ay", item.monthName),
                    y: .value("Kitap Sayısı", item.count)
                )
                .foregroundStyle(AppColors.primary)
            }
        }
    }

    @ViewBuilder
    private var monthlyPagesChart: some View {
        Chart(monthlyPageCounts) { item in
            if chartStyle == .bar {
                BarMark(
                    x: .value("Ay", item.monthName),
                    y: .value("Okunan Sayfa", item.pages)
                )
                .foregroundStyle(AppColors.statusReading.gradient)
                .cornerRadius(6)
            } else {
                AreaMark(
                    x: .value("Ay", item.monthName),
                    y: .value("Okunan Sayfa", item.pages)
                )
                .foregroundStyle(
                    LinearGradient(
                        colors: [AppColors.statusReading.opacity(0.25), Color.clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                LineMark(
                    x: .value("Ay", item.monthName),
                    y: .value("Okunan Sayfa", item.pages)
                )
                .foregroundStyle(AppColors.statusReading)
                .lineStyle(StrokeStyle(lineWidth: 2.5))
                PointMark(
                    x: .value("Ay", item.monthName),
                    y: .value("Okunan Sayfa", item.pages)
                )
                .foregroundStyle(AppColors.statusReading)
            }
        }
    }
}
