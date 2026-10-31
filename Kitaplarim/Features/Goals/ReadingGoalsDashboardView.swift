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
    var isSheet: Bool = false
    @Query private var books: [Book]
    @Query private var dailyLogs: [DailyReadingLog]
    @Query private var sessions: [ReadingSession]
    @AppStorage("dailyPageGoal") private var dailyPageGoal: Int = 0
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

    @State private var statsVM = StatisticsViewModel()
    @State private var selectedYear: Int = Calendar.current.component(.year, from: Date())
    @State private var chartMetric: DashboardChartMetric = .books
    @State private var chartStyle: DashboardChartStyle = .bar
    @State private var expandedGenreName: String? = nil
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
                        .foregroundStyle(AppColors.primaryText)
                    Spacer()
                    Picker("Yıl", selection: $selectedYear) {
                        ForEach(availableYears, id: \.self) { year in
                            Text(String(year)).tag(year)
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(AppColors.accent)
                }
                .padding(.horizontal, AppSpacing.sm)

                // ─── Daily Reading Goal & Streak Card ──────────────────────────
                DailyReadingGoalCard(
                    todayPages: statsVM.todayPages,
                    dailyGoal: $dailyPageGoal,
                    streakResult: statsVM.streakResult,
                    last7Days: statsVM.last7DaysBars
                )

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

                // ─── 4-Tile Quick Metrics Grid ─────────────────────────────────
                LazyVGrid(columns: [GridItem(.flexible(), spacing: AppSpacing.md), GridItem(.flexible(), spacing: AppSpacing.md)], spacing: AppSpacing.md) {
                    metricTile(
                        title: "Okunan Sayfa",
                        value: "\(statsVM.currentYearPagesRead)",
                        unit: "sayfa",
                        icon: "doc.text.fill",
                        color: AppColors.primary
                    )
                    metricTile(
                        title: "Tamamlanan",
                        value: "\(statsVM.currentYearFinishedBooks)",
                        unit: "kitap",
                        icon: "checkmark.seal.fill",
                        color: AppColors.success
                    )
                    metricTile(
                        title: "Aylık Ortalama",
                        value: String(format: "%.1f", statsVM.averageBooksPerMonth),
                        unit: "kitap/ay",
                        icon: "calendar.badge.clock",
                        color: .purple
                    )
                    metricTile(
                        title: "Ort. Sayfa Boyutu",
                        value: statsVM.averageBookPages > 0 ? "\(statsVM.averageBookPages)" : "—",
                        unit: "sayfa",
                        icon: "book.pages.fill",
                        color: .teal
                    )
                }

                // ─── Reading Streak & Activity Heatmap ─────────────────────────
                ReadingHeatmapView()

                // ─── Monthly Reading Chart ─────────────────────────────────────
                VStack(alignment: .leading, spacing: AppSpacing.md) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Aylık Okuma Grafiği")
                            .font(.headline)
                            .foregroundStyle(AppColors.primaryText)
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
                            Chart(statsVM.monthlyCounts) { item in
                                if chartStyle == .bar {
                                    BarMark(
                                        x: .value("Ay", item.monthName),
                                        y: .value("Kitap Sayısı", item.count)
                                    )
                                    .foregroundStyle(AppColors.accent.gradient)
                                    .cornerRadius(6)
                                } else {
                                    AreaMark(
                                        x: .value("Ay", item.monthName),
                                        y: .value("Kitap Sayısı", item.count)
                                    )
                                    .foregroundStyle(
                                        LinearGradient(
                                            colors: [AppColors.accent.opacity(0.25), .clear],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                                    LineMark(
                                        x: .value("Ay", item.monthName),
                                        y: .value("Kitap Sayısı", item.count)
                                    )
                                    .foregroundStyle(AppColors.accent)
                                    .lineStyle(StrokeStyle(lineWidth: 2.5))
                                    PointMark(
                                        x: .value("Ay", item.monthName),
                                        y: .value("Kitap Sayısı", item.count)
                                    )
                                    .foregroundStyle(AppColors.accent)
                                }
                            }
                        } else {
                            Chart(statsVM.monthlyPageCounts) { item in
                                if chartStyle == .bar {
                                    BarMark(
                                        x: .value("Ay", item.monthName),
                                        y: .value("Okunan Sayfa", item.pages)
                                    )
                                    .foregroundStyle(AppColors.info.gradient)
                                    .cornerRadius(6)
                                } else {
                                    AreaMark(
                                        x: .value("Ay", item.monthName),
                                        y: .value("Okunan Sayfa", item.pages)
                                    )
                                    .foregroundStyle(
                                        LinearGradient(
                                            colors: [AppColors.info.opacity(0.25), .clear],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                                    LineMark(
                                        x: .value("Ay", item.monthName),
                                        y: .value("Okunan Sayfa", item.pages)
                                    )
                                    .foregroundStyle(AppColors.info)
                                    .lineStyle(StrokeStyle(lineWidth: 2.5))
                                    PointMark(
                                        x: .value("Ay", item.monthName),
                                        y: .value("Okunan Sayfa", item.pages)
                                    )
                                    .foregroundStyle(AppColors.info)
                                }
                            }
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

                // ─── Top Genres Breakdown with Book Reveal ─────────────────────
                if !statsVM.topGenres.isEmpty {
                    VStack(alignment: .leading, spacing: AppSpacing.md) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("En Çok Okunan Türler")
                                    .font(.headline)
                                    .foregroundStyle(AppColors.primaryText)
                                Text("Tür altındaki kitapları görmek için dokunun.")
                                    .font(.caption)
                                    .foregroundStyle(AppColors.secondaryText)
                            }
                            Spacer()
                            Image(systemName: "square.grid.2x2.fill")
                                .foregroundStyle(AppColors.accent)
                        }

                        VStack(spacing: 12) {
                            ForEach(statsVM.topGenres) { genre in
                                VStack(alignment: .leading, spacing: 8) {
                                    Button {
                                        withAnimation(.spring(response: 0.3)) {
                                            if expandedGenreName == genre.name {
                                                expandedGenreName = nil
                                            } else {
                                                expandedGenreName = genre.name
                                            }
                                        }
                                        HapticManager.selection()
                                    } label: {
                                        HStack {
                                            Circle()
                                                .fill(genre.color)
                                                .frame(width: 10, height: 10)
                                            Text(genre.name)
                                                .font(.subheadline.bold())
                                                .foregroundStyle(AppColors.primaryText)
                                            Spacer()
                                            Text("\(genre.count) kitap")
                                                .font(.subheadline)
                                                .foregroundStyle(AppColors.secondaryText)
                                            Image(systemName: expandedGenreName == genre.name ? "chevron.up" : "chevron.down")
                                                .font(.caption2.bold())
                                                .foregroundStyle(AppColors.tertiaryText)
                                        }
                                    }
                                    .buttonStyle(.plain)

                                    if expandedGenreName == genre.name {
                                        VStack(alignment: .leading, spacing: 8) {
                                            Divider()
                                            ForEach(genre.books) { book in
                                                NavigationLink(destination: BookDetailView(book: book)) {
                                                    HStack(spacing: 10) {
                                                        BookCoverView(book: book, width: 32, height: 48, cornerRadius: 4, shadowRadius: 2)
                                                        VStack(alignment: .leading, spacing: 2) {
                                                            Text(book.title)
                                                                .font(.caption.bold())
                                                                .foregroundStyle(AppColors.primaryText)
                                                                .lineLimit(1)
                                                            if let author = book.authors.first {
                                                                Text(author)
                                                                    .font(.caption2)
                                                                    .foregroundStyle(AppColors.secondaryText)
                                                                    .lineLimit(1)
                                                            }
                                                        }
                                                        Spacer()
                                                        if let p = book.pageCount, p > 0 {
                                                            Text("\(p) sf")
                                                                .font(.caption2)
                                                                .foregroundStyle(AppColors.secondaryText)
                                                        }
                                                    }
                                                    .padding(.vertical, 3)
                                                }
                                                .buttonStyle(.plain)
                                            }
                                        }
                                        .padding(.leading, 18)
                                        .transition(.opacity.combined(with: .move(edge: .top)))
                                    }
                                }
                                if genre.id != statsVM.topGenres.last?.id {
                                    Divider()
                                }
                            }
                        }
                    }
                    .appCardStyle()
                }

                // ─── Top Authors Section ───────────────────────────────────────
                if !statsVM.topAuthors.isEmpty {
                    VStack(alignment: .leading, spacing: AppSpacing.sm) {
                        HStack {
                            Text("En Çok Okunan Yazarlar")
                                .font(.headline)
                                .foregroundStyle(AppColors.primaryText)
                            Spacer()
                            Image(systemName: "person.2.fill")
                                .foregroundStyle(AppColors.accent)
                        }

                        VStack(spacing: 0) {
                            ForEach(Array(statsVM.topAuthors.enumerated()), id: \.element.id) { index, author in
                                HStack {
                                    Text("\(index + 1)")
                                        .font(.caption.bold())
                                        .foregroundStyle(AppColors.tertiaryText)
                                        .frame(width: 20, alignment: .leading)

                                    Text(author.name)
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(AppColors.primaryText)

                                    Spacer()

                                    Text("\(author.count) kitap")
                                        .font(.subheadline)
                                        .foregroundStyle(AppColors.secondaryText)
                                }
                                .padding(.vertical, 8)

                                if index < statsVM.topAuthors.count - 1 {
                                    Divider()
                                }
                            }
                        }
                    }
                    .appCardStyle()
                }
                // ─── Rating Distribution Section ───────────────────────────────
                if statsVM.totalRatedBooksCount > 0 {
                    VStack(alignment: .leading, spacing: AppSpacing.md) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Değerlendirme Dağılımı")
                                    .font(.headline)
                                    .foregroundStyle(AppColors.primaryText)
                                Text("\(statsVM.totalRatedBooksCount) kitap puanlandı • Ortalama \(String(format: "%.1f", statsVM.averageRating)) ★")
                                    .font(.caption)
                                    .foregroundStyle(AppColors.secondaryText)
                            }
                            Spacer()
                            Image(systemName: "star.leadinghalf.filled")
                                .foregroundStyle(.orange)
                        }

                        VStack(spacing: 8) {
                            ForEach(statsVM.ratingDistribution.reversed()) { item in
                                let ratio = statsVM.totalRatedBooksCount > 0 ? Double(item.count) / Double(statsVM.totalRatedBooksCount) : 0.0
                                HStack(spacing: 8) {
                                    HStack(spacing: 2) {
                                        Text("\(item.stars)")
                                            .font(AppTypography.captionSmall.bold())
                                            .foregroundStyle(AppColors.textPrimary)
                                        Image(systemName: "star.fill")
                                            .font(.system(size: 9))
                                            .foregroundStyle(.orange)
                                    }
                                    .frame(width: 26, alignment: .trailing)

                                    GeometryReader { geo in
                                        ZStack(alignment: .leading) {
                                            Capsule()
                                                .fill(Color(.tertiarySystemFill))
                                            Capsule()
                                                .fill(Color.orange)
                                                .frame(width: max(ratio > 0 ? 6 : 0, geo.size.width * CGFloat(ratio)))
                                        }
                                    }
                                    .frame(height: 7)

                                    Text("\(item.count)")
                                        .font(AppTypography.captionSmall)
                                        .foregroundStyle(AppColors.textSecondary)
                                        .frame(width: 24, alignment: .leading)
                                }
                            }
                        }
                    }
                    .appCardStyle()
                }

                // ─── Badges & Achievements Section ─────────────────────────────
                BadgesGridSection(badges: statsVM.badges)

            }
            .padding(AppSpacing.md)
        }
        .background(AppColors.background.ignoresSafeArea())
        .navigationTitle("Okuma Analizi & Hedefler")
        .navigationBarTitleDisplayMode(.inline)
        .transparentNavigationBar()
        .onAppear {
            updateStats()
        }
        .onChange(of: selectedYear) { _, _ in
            updateStats()
        }
        .onChange(of: books) { _, _ in
            updateStats()
        }
        .onChange(of: dailyLogs) { _, _ in
            updateStats()
        }
        .onChange(of: sessions) { _, _ in
            updateStats()
        }
        .onChange(of: dailyPageGoal) { _, _ in
            updateStats()
        }
        .logViewAppearance("ReadingGoalsDashboardView")
    }

    private func updateStats() {
        statsVM.selectedYear = selectedYear
        statsVM.update(from: books)
        statsVM.updateDailyAndStreak(
            dailyLogs: dailyLogs,
            sessions: sessions,
            books: books,
            dailyGoal: dailyPageGoal
        )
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
                        .foregroundStyle(AppColors.primaryText)
                    Text(unit)
                        .font(.caption)
                        .foregroundStyle(AppColors.secondaryText)
                }
                Text(title)
                    .font(.caption)
                    .foregroundStyle(AppColors.secondaryText)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .appCardStyle()
    }
}
