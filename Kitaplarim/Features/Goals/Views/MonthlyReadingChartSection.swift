//
//  MonthlyReadingChartSection.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI
import Charts

enum DashboardChartMetric: String, CaseIterable, Identifiable {
    case pages = "Sayfa"
    case books = "Kitap"
    var id: String { rawValue }
}

enum ChartDisplayMode: String, CaseIterable, Identifiable {
    case monthly = "Aylık"
    case cumulative = "Toplam"
    var id: String { rawValue }
}

struct MonthlyReadingChartSection: View {
    let comparison: CumulativeYearComparison

    @State private var displayMode: ChartDisplayMode = .monthly
    @State private var chartMetric: DashboardChartMetric = .pages
    @State private var selectedMonthName: String? = nil
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var currentYearLabel: String { String(comparison.selectedYear) }
    private var previousYearLabel: String { String(comparison.previousYear) }
    private var showPreviousYear: Bool { comparison.canComparePreviousYear(for: chartMetric) }

    private func cumulativeValue(for point: CumulativeMonthPoint) -> Int {
        chartMetric == .books ? point.cumulativeBooks : point.cumulativePages
    }

    private func monthlyValue(for point: CumulativeMonthPoint) -> Int {
        chartMetric == .books ? point.monthlyBooks : point.monthlyPages
    }

    private var unitLabel: String {
        chartMetric == .books ? "kitap" : "sayfa"
    }

    private var cardTitle: String {
        displayMode == .monthly ? "Aylık Okuma" : "Yıl Toplamı"
    }

    private var activeSubtitle: String {
        let base: String
        switch displayMode {
        case .monthly:
            let focusMonth = selectedMonthName ?? comparison.currentSeries.last?.monthName
            if let focusMonth,
               let cur = comparison.currentSeries.first(where: { $0.monthName == focusMonth }) {
                let curText = "\(monthlyValue(for: cur).formatted(.number)) \(unitLabel)"
                if showPreviousYear,
                   let prev = comparison.previousSeries.first(where: { $0.month == cur.month }) {
                    let prevText = "\(monthlyValue(for: prev).formatted(.number)) \(unitLabel)"
                    base = "\(cur.monthName): \(curText) · \(previousYearLabel) \(cur.monthName): \(prevText)"
                } else {
                    base = "\(cur.monthName): \(curText)"
                }
            } else {
                base = "\(currentYearLabel) aylık okuma"
            }

        case .cumulative:
            if let monthName = selectedMonthName,
               let cur = comparison.currentSeries.first(where: { $0.monthName == monthName }) {
                let cumText = cumulativeValue(for: cur).formatted(.number)
                let monText = monthlyValue(for: cur).formatted(.number)
                var parts = ["\(currentYearLabel)'da \(cumText) \(unitLabel) (bu ay \(monText))"]
                if showPreviousYear,
                   let prev = comparison.previousSeries.first(where: { $0.month == cur.month }) {
                    parts.append("\(previousYearLabel)'te \(cumulativeValue(for: prev).formatted(.number)) \(unitLabel)")
                }
                base = "\(monthName): " + parts.joined(separator: " · ")
            } else if let summary = comparison.comparisonSummary(for: chartMetric) {
                base = summary
            } else {
                base = "\(currentYearLabel) yılı toplamı"
            }
        }

        if chartMetric == .pages {
            return "\(base) · \(comparison.pageSource.subtitleText)"
        }
        return base
    }

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .center, spacing: 8) {
                    Text(cardTitle)
                        .font(AppTypography.cardTitle)
                        .foregroundStyle(AppColors.primaryText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)

                    Spacer(minLength: 8)

                    Picker("Görünüm", selection: $displayMode) {
                        ForEach(ChartDisplayMode.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    .fixedSize()
                }

                Text(activeSubtitle)
                    .font(AppTypography.caption)
                    .foregroundStyle(selectedMonthName != nil ? AppColors.primary : AppColors.secondaryText)
                    .lineLimit(2)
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

            chartBody
                .frame(height: 240)
                .padding(.vertical, 4)
                .animation(reduceMotion ? nil : AppAnimation.easeOut, value: chartMetric)
                .animation(reduceMotion ? nil : AppAnimation.easeOut, value: displayMode)
                .accessibilityChartDescriptor(
                    ReadingChartDescriptor(
                        comparison: comparison,
                        metric: chartMetric,
                        mode: displayMode
                    )
                )

            if showPreviousYear {
                HStack(spacing: 16) {
                    HStack(spacing: 6) {
                        if displayMode == .monthly {
                            RoundedRectangle(cornerRadius: 2)
                                .fill(AppColors.primary)
                                .frame(width: 12, height: 10)
                        } else {
                            Rectangle()
                                .fill(AppColors.primary)
                                .frame(width: 16, height: 2.5)
                        }
                        Text(currentYearLabel)
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColors.textPrimary)
                    }
                    HStack(spacing: 6) {
                        if displayMode == .monthly {
                            Rectangle()
                                .fill(AppColors.textPrimary.opacity(0.6))
                                .frame(width: 14, height: 2)
                        } else {
                            HStack(spacing: 2) {
                                Rectangle().fill(AppColors.textTertiary).frame(width: 4, height: 1.5)
                                Rectangle().fill(AppColors.textTertiary).frame(width: 4, height: 1.5)
                                Rectangle().fill(AppColors.textTertiary).frame(width: 4, height: 1.5)
                            }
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
        .onChange(of: displayMode) { _, _ in
            HapticManager.selection()
        }
        .onChange(of: selectedMonthName) { oldValue, newValue in
            if newValue != nil && newValue != oldValue {
                HapticManager.selection()
            }
        }
    }

    @ViewBuilder
    private var chartBody: some View {
        if displayMode == .monthly {
            monthlyBarChart
        } else {
            cumulativeLineChart
        }
    }

    private var monthlyBarChart: some View {
        let maxMonth = comparison.currentSeries.last?.month ?? 12
        let matchingPrev = showPreviousYear
            ? comparison.previousSeries.filter { $0.month <= maxMonth && monthlyValue(for: $0) > 0 }
            : []

        return Chart {
            ForEach(comparison.currentSeries) { point in
                BarMark(
                    x: .value("Ay", point.monthName),
                    y: .value(unitLabel, monthlyValue(for: point))
                )
                .foregroundStyle(AppColors.primary)
                .cornerRadius(4)
            }

            ForEach(matchingPrev) { point in
                RectangleMark(
                    x: .value("Ay", point.monthName),
                    y: .value(unitLabel, monthlyValue(for: point)),
                    width: .ratio(0.85),
                    height: 2
                )
                .foregroundStyle(AppColors.textPrimary.opacity(0.6))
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

    private var cumulativeLineChart: some View {
        Chart {
            if showPreviousYear {
                ForEach(comparison.previousSeries) { point in
                    LineMark(
                        x: .value("Ay", point.monthName),
                        y: .value(unitLabel, cumulativeValue(for: point)),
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
                    y: .value(unitLabel, cumulativeValue(for: point)),
                    series: .value("Yıl", currentYearLabel)
                )
                .foregroundStyle(AppColors.primary)
                .lineStyle(StrokeStyle(lineWidth: 2.5))
                .interpolationMethod(.monotone)
            }

            if let last = comparison.currentSeries.last {
                PointMark(
                    x: .value("Ay", last.monthName),
                    y: .value(unitLabel, cumulativeValue(for: last))
                )
                .foregroundStyle(AppColors.primary)
                .symbolSize(48)
                .annotation(position: .top, alignment: .trailing) {
                    Text("Toplam \(cumulativeValue(for: last).formatted(.number))")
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

private struct ReadingChartDescriptor: AXChartDescriptorRepresentable {
    let comparison: CumulativeYearComparison
    let metric: DashboardChartMetric
    let mode: ChartDisplayMode

    private func yValue(for point: CumulativeMonthPoint) -> Int {
        switch (mode, metric) {
        case (.monthly, .books):    return point.monthlyBooks
        case (.monthly, .pages):    return point.monthlyPages
        case (.cumulative, .books): return point.cumulativeBooks
        case (.cumulative, .pages): return point.cumulativePages
        }
    }

    func makeChartDescriptor() -> AXChartDescriptor {
        let unit = metric == .books ? "kitap" : "sayfa"
        let xAxis = AXCategoricalDataAxisDescriptor(
            title: "Ay",
            categoryOrder: Calendar.current.shortMonthSymbols.map { $0.capitalized }
        )

        let showPrev = comparison.canComparePreviousYear(for: metric)
        let maxCurrent = comparison.currentSeries.map(yValue).max() ?? 0
        let maxPrev = showPrev ? (comparison.previousSeries.map(yValue).max() ?? 0) : 0
        let upper = Double(max(1, max(maxCurrent, maxPrev)))

        let yTitle: String
        switch (mode, metric) {
        case (.monthly, .books):    yTitle = "Aylık kitap"
        case (.monthly, .pages):    yTitle = "Aylık sayfa"
        case (.cumulative, .books): yTitle = "Toplam kitap"
        case (.cumulative, .pages): yTitle = "Toplam sayfa"
        }

        let yAxis = AXNumericDataAxisDescriptor(
            title: yTitle,
            range: 0...upper,
            gridlinePositions: []
        ) { value in
            "\(Int(value)) \(unit)"
        }

        let isContinuous = mode == .cumulative
        var series: [AXDataSeriesDescriptor] = [
            AXDataSeriesDescriptor(
                name: String(comparison.selectedYear),
                isContinuous: isContinuous,
                dataPoints: comparison.currentSeries.map { pt in
                    AXDataPoint(x: pt.monthName, y: Double(yValue(for: pt)))
                }
            )
        ]

        if showPrev {
            series.append(
                AXDataSeriesDescriptor(
                    name: String(comparison.previousYear),
                    isContinuous: isContinuous,
                    dataPoints: comparison.previousSeries.map { pt in
                        AXDataPoint(x: pt.monthName, y: Double(yValue(for: pt)))
                    }
                )
            )
        }

        let title = mode == .monthly
            ? "\(comparison.selectedYear) aylık okuma"
            : "\(comparison.selectedYear) yıllık toplam okuma"

        return AXChartDescriptor(
            title: title,
            summary: mode == .cumulative ? comparison.comparisonSummary(for: metric) : nil,
            xAxis: xAxis,
            yAxis: yAxis,
            additionalAxes: [],
            series: series
        )
    }
}
