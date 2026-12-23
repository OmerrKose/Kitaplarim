//
//  MonthlyReadingChartSection.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI
import Charts

enum DashboardChartMetric: String, CaseIterable, Identifiable {
    case books = "Kitap"
    case pages = "Sayfa"
    var id: String { rawValue }
}

struct MonthlyReadingChartSection: View {
    let comparison: CumulativeYearComparison

    @State private var chartMetric: DashboardChartMetric = .books
    @State private var selectedMonthName: String? = nil
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var currentYearLabel: String { String(comparison.selectedYear) }
    private var previousYearLabel: String { String(comparison.previousYear) }

    private func value(for point: CumulativeMonthPoint) -> Int {
        chartMetric == .books ? point.cumulativeBooks : point.cumulativePages
    }

    private func monthlyValue(for point: CumulativeMonthPoint) -> Int {
        chartMetric == .books ? point.monthlyBooks : point.monthlyPages
    }

    private var unitLabel: String {
        chartMetric == .books ? "kitap" : "sayfa"
    }

    private var selectionCallout: String? {
        guard let monthName = selectedMonthName else { return nil }
        let cur = comparison.currentSeries.first { $0.monthName == monthName }
        let prev = comparison.previousSeries.first { $0.monthName == monthName }
        guard cur != nil || prev != nil else { return nil }

        var parts: [String] = []
        if let cur {
            let cumText = value(for: cur).formatted(.number)
            let monText = monthlyValue(for: cur).formatted(.number)
            parts.append("\(currentYearLabel)'da \(cumText) \(unitLabel) (bu ay \(monText))")
        }
        if let prev {
            let prevText = value(for: prev).formatted(.number)
            parts.append("\(previousYearLabel)'te \(prevText) \(unitLabel)")
        }
        return "\(monthName): " + parts.joined(separator: " · ")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Yıllık Birikim")
                    .font(AppTypography.cardTitle)
                    .foregroundStyle(AppColors.primaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)

                if let callout = selectionCallout {
                    Text(callout)
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.primary)
                        .lineLimit(2)
                } else if let summary = comparison.comparisonSummary(for: chartMetric) {
                    Text(summary)
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.secondaryText)
                } else {
                    Text("\(currentYearLabel) yılı toplamı")
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.secondaryText)
                }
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

            cumulativeChart
                .frame(height: 240)
                .padding(.vertical, 4)
                .animation(reduceMotion ? nil : AppAnimation.easeOut, value: chartMetric)
                .accessibilityChartDescriptor(
                    CumulativeChartDescriptor(comparison: comparison, metric: chartMetric)
                )

            if comparison.hasPreviousYearData {
                HStack(spacing: 16) {
                    HStack(spacing: 6) {
                        Rectangle()
                            .fill(AppColors.primary)
                            .frame(width: 16, height: 2.5)
                        Text(currentYearLabel)
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColors.textPrimary)
                    }
                    HStack(spacing: 6) {
                        HStack(spacing: 2) {
                            Rectangle().fill(AppColors.textTertiary).frame(width: 4, height: 1.5)
                            Rectangle().fill(AppColors.textTertiary).frame(width: 4, height: 1.5)
                            Rectangle().fill(AppColors.textTertiary).frame(width: 4, height: 1.5)
                        }
                        Text(previousYearLabel)
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColors.textSecondary)
                    }
                    Spacer()
                }
            }
        }
        .appCardStyle()
        .onChange(of: selectedMonthName) { oldValue, newValue in
            if newValue != nil && newValue != oldValue {
                HapticManager.selection()
            }
        }
    }

    private var cumulativeChart: some View {
        Chart {
            if comparison.hasPreviousYearData {
                ForEach(comparison.previousSeries) { point in
                    LineMark(
                        x: .value("Ay", point.monthName),
                        y: .value(unitLabel, value(for: point)),
                        series: .value("Yıl", previousYearLabel)
                    )
                    .foregroundStyle(AppColors.textTertiary)
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                    .interpolationMethod(.monotone)
                }
            }

            ForEach(comparison.currentSeries) { point in
                LineMark(
                    x: .value("Ay", point.monthName),
                    y: .value(unitLabel, value(for: point)),
                    series: .value("Yıl", currentYearLabel)
                )
                .foregroundStyle(AppColors.primary)
                .lineStyle(StrokeStyle(lineWidth: 2.5))
                .interpolationMethod(.monotone)
            }

            if let last = comparison.currentSeries.last {
                PointMark(
                    x: .value("Ay", last.monthName),
                    y: .value(unitLabel, value(for: last))
                )
                .foregroundStyle(AppColors.primary)
                .symbolSize(48)
                .annotation(position: .top, alignment: .trailing) {
                    Text(value(for: last).formatted(.number))
                        .font(AppTypography.captionBold)
                        .monospacedDigit()
                        .foregroundStyle(AppColors.primary)
                }
            }

            if let selectedMonthName {
                RuleMark(x: .value("Seçili Ay", selectedMonthName))
                    .foregroundStyle(AppColors.border)
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
            }
        }
        .chartXSelection(value: $selectedMonthName)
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
}

private struct CumulativeChartDescriptor: AXChartDescriptorRepresentable {
    let comparison: CumulativeYearComparison
    let metric: DashboardChartMetric

    func makeChartDescriptor() -> AXChartDescriptor {
        let unit = metric == .books ? "kitap" : "sayfa"
        let xAxis = AXCategoricalDataAxisDescriptor(
            title: "Ay",
            categoryOrder: Calendar.current.shortMonthSymbols.map { $0.capitalized }
        )

        let maxCurrent = comparison.currentSeries.map { metric == .books ? $0.cumulativeBooks : $0.cumulativePages }.max() ?? 0
        let maxPrev = comparison.previousSeries.map { metric == .books ? $0.cumulativeBooks : $0.cumulativePages }.max() ?? 0
        let upper = Double(max(1, max(maxCurrent, maxPrev)))

        let yAxis = AXNumericDataAxisDescriptor(
            title: metric == .books ? "Toplam Kitap" : "Toplam Sayfa",
            range: 0...upper,
            gridlinePositions: []
        ) { value in
            "\(Int(value)) \(unit)"
        }

        var series: [AXDataSeriesDescriptor] = [
            AXDataSeriesDescriptor(
                name: String(comparison.selectedYear),
                isContinuous: true,
                dataPoints: comparison.currentSeries.map { pt in
                    let y = Double(metric == .books ? pt.cumulativeBooks : pt.cumulativePages)
                    return AXDataPoint(x: pt.monthName, y: y)
                }
            )
        ]

        if comparison.hasPreviousYearData {
            series.append(
                AXDataSeriesDescriptor(
                    name: String(comparison.previousYear),
                    isContinuous: true,
                    dataPoints: comparison.previousSeries.map { pt in
                        let y = Double(metric == .books ? pt.cumulativeBooks : pt.cumulativePages)
                        return AXDataPoint(x: pt.monthName, y: y)
                    }
                )
            )
        }

        return AXChartDescriptor(
            title: "\(comparison.selectedYear) yıllık birikimli okuma",
            summary: comparison.comparisonSummary(for: metric),
            xAxis: xAxis,
            yAxis: yAxis,
            additionalAxes: [],
            series: series
        )
    }
}
