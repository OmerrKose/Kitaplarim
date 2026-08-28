//
//  ReadingGoalsDashboardView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.02.2026.
//

import SwiftUI
import SwiftData
import Charts

struct ReadingGoalsDashboardView: View {
    @Query private var books: [Book]

    @State private var statsVM = StatisticsViewModel()
    @State private var selectedYear: Int = Calendar.current.component(.year, from: Date())
    @State private var showDetailedAnalytics = false
    @AppStorage("yearlyReadingGoal_2026") private var yearlyGoal2026: Int = 12
    @AppStorage("yearlyReadingGoal_2025") private var yearlyGoal2025: Int = 12

    private var activeYearlyGoalBinding: Binding<Int> {
        Binding(
            get: {
                if selectedYear == 2026 { return yearlyGoal2026 }
                if selectedYear == 2025 { return yearlyGoal2025 }
                return UserDefaults.standard.integer(forKey: "yearlyReadingGoal_\(selectedYear)") > 0
                    ? UserDefaults.standard.integer(forKey: "yearlyReadingGoal_\(selectedYear)")
                    : 12
            },
            set: { newValue in
                if selectedYear == 2026 { yearlyGoal2026 = newValue }
                else if selectedYear == 2025 { yearlyGoal2025 = newValue }
                else { UserDefaults.standard.set(newValue, forKey: "yearlyReadingGoal_\(selectedYear)") }
            }
        )
    }

    private var availableYears: [Int] {
        let currentYear = Calendar.current.component(.year, from: Date())
        var years = Set<Int>([currentYear, currentYear - 1])
        for book in books {
            if let finishedDate = book.finishedDate {
                years.insert(Calendar.current.component(.year, from: finishedDate))
            }
        }
        return Array(years).sorted(by: >)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: AppSpacing.lg) {

                // ─── Year Selector Picker ──────────────────────────────────────
                HStack {
                    Text("Yıl Seçimi")
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Spacer()
                    Picker("Yıl", selection: $selectedYear) {
                        ForEach(availableYears, id: \.self) { year in
                            Text(String(year)).tag(year)
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(.indigo)
                }
                .padding(.horizontal, AppSpacing.md)

                // ─── Reading Goal Card ─────────────────────────────────────────
                ReadingGoalCard(
                    currentYear: selectedYear,
                    currentFinished: statsVM.currentYearFinishedBooks,
                    yearlyGoal: activeYearlyGoalBinding,
                    statusText: statsVM.goalStatusText(
                        current: statsVM.currentYearFinishedBooks,
                        target: activeYearlyGoalBinding.wrappedValue
                    )
                )

                // ─── Total Pages & Quick Metrics Card ──────────────────────────
                HStack(spacing: AppSpacing.md) {
                    metricTile(
                        title: "Okunan Sayfa",
                        value: "\(statsVM.totalPagesRead)",
                        unit: "sayfa",
                        icon: "doc.text.fill",
                        color: .indigo
                    )
                    metricTile(
                        title: "Tamamlanan",
                        value: "\(statsVM.readBooks)",
                        unit: "kitap",
                        icon: "checkmark.seal.fill",
                        color: .green
                    )
                }

                // ─── Monthly Reading Chart ─────────────────────────────────────
                VStack(alignment: .leading, spacing: AppSpacing.md) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack {
                                Text("Aylık Okuma Grafiği")
                                    .font(.headline)
                                Image(systemName: "arrow.up.left.and.arrow.down.right")
                                    .font(.caption2)
                                    .foregroundStyle(.indigo)
                            }
                            Text("\(String(selectedYear)) Yılı Tamamlanan Kitaplar (Detay için dokunun)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chart.bar.fill")
                            .foregroundStyle(.indigo)
                    }

                    Chart(statsVM.monthlyCounts) { item in
                        BarMark(
                            x: .value("Ay", item.monthName),
                            y: .value("Kitap Sayısı", item.count)
                        )
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.indigo, .purple],
                                startPoint: .bottom,
                                endPoint: .top
                            )
                        )
                        .cornerRadius(6)
                    }
                    .frame(height: 210)
                    .padding(.bottom, 8)
                    .chartYAxis {
                        AxisMarks(position: .leading)
                    }
                    .chartXAxis {
                        AxisMarks { value in
                            AxisValueLabel()
                                .font(.caption2)
                        }
                    }
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    showDetailedAnalytics = true
                }
                .padding(AppSpacing.md)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color(.secondarySystemGroupedBackground))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color(.separator).opacity(0.5), lineWidth: 1)
                )

                // ─── Top Genres Breakdown ──────────────────────────────────────
                if !statsVM.topGenres.isEmpty {
                    VStack(alignment: .leading, spacing: AppSpacing.md) {
                        HStack {
                            Text("En Çok Okunan Türler")
                                .font(.headline)
                            Spacer()
                            Image(systemName: "square.grid.2x2.fill")
                                .foregroundStyle(.teal)
                        }

                        VStack(spacing: 10) {
                            ForEach(statsVM.topGenres) { genre in
                                HStack {
                                    Circle()
                                        .fill(genre.color)
                                        .frame(width: 10, height: 10)
                                    Text(genre.name)
                                        .font(.subheadline)
                                    Spacer()
                                    Text("\(genre.count) kitap")
                                        .font(.subheadline.bold())
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    .padding(AppSpacing.md)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color(.secondarySystemGroupedBackground))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color(.separator).opacity(0.5), lineWidth: 1)
                    )
                }

                // ─── Badges & Achievements Section ─────────────────────────────
                BadgesGridSection(badges: statsVM.badges)

            }
            .padding(AppSpacing.md)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Okuma Analizi & Hedefler")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showDetailedAnalytics) {
            DetailedAnalyticsSheet()
        }
        .onAppear {
            statsVM.selectedYear = selectedYear
            statsVM.update(from: books)
        }
        .onChange(of: selectedYear) { _, newYear in
            statsVM.selectedYear = newYear
            statsVM.update(from: books)
        }
        .onChange(of: books.count) { _, _ in
            statsVM.update(from: books)
        }
        .logViewAppearance("ReadingGoalsDashboardView")
    }

    // MARK: - Metric Tile Helper

    private func metricTile(title: String, value: String, unit: String, icon: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(color)
                    .font(.title3)
                Spacer()
            }
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(value)
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundStyle(.primary)
                    Text(unit)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(AppSpacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemGroupedBackground))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color(.separator).opacity(0.5), lineWidth: 1)
        )
    }
}
