//
//  DetailedAnalyticsSheet.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 28.08.2026.
//

import SwiftUI
import SwiftData
import Charts

enum ChartMetric: String, CaseIterable, Identifiable {
    case books = "Kitap Sayısı"
    case pages = "Okunan Sayfa"
    var id: String { rawValue }
}

enum DetailedChartStyle: String, CaseIterable, Identifiable {
    case bar = "Çubuk"
    case line = "Çizgi"
    var id: String { rawValue }
}

struct DetailedAnalyticsSheet: View {
    @Query private var books: [Book]
    @Environment(\.dismiss) private var dismiss

    @State private var chartMetric: ChartMetric = .pages
    @State private var chartStyle: DetailedChartStyle = .bar
    @State private var selectedMonthName: String? = nil
    @State private var selectedYear: Int = Calendar.current.component(.year, from: Date())

    private let monthNames = ["Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran", "Temmuz", "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık"]

    // Dynamically available years from library data
    private var availableYears: [Int] {
        let current = Calendar.current.component(.year, from: Date())
        var years = Set<Int>([current, current - 1])
        for book in books {
            if let d = book.finishedDate {
                years.insert(Calendar.current.component(.year, from: d))
            }
        }
        return Array(years).sorted(by: >)
    }

    // Filter books completed in selected year
    private var readBooksInYear: [Book] {
        books.filter { book in
            guard book.status == .read, let date = book.finishedDate else { return false }
            return Calendar.current.component(.year, from: date) == selectedYear
        }
    }

    // Monthly breakdown data (books & pages)
    private var monthlyData: [(monthIndex: Int, monthName: String, shortName: String, bookCount: Int, pageCount: Int, books: [Book])] {
        let cal = Calendar.current
        let currentYear = cal.component(.year, from: Date())
        let currentMonth = cal.component(.month, from: Date())
        let activeReadingPages = books.filter { $0.status == .reading }.reduce(0) { $0 + ($1.currentPage ?? 0) }

        return (1...12).map { month in
            let monthBooks = readBooksInYear.filter { b in
                guard let d = b.finishedDate else { return false }
                return cal.component(.month, from: d) == month
            }
            let name = monthNames[month - 1]
            var pages = monthBooks.reduce(0) { $0 + ($1.pageCount ?? 0) }
            if selectedYear == currentYear && month == currentMonth {
                pages += activeReadingPages
            }
            return (monthIndex: month, monthName: name, shortName: String(name.prefix(3)), bookCount: monthBooks.count, pageCount: pages, books: monthBooks)
        }
    }

    private var totalYearPages: Int {
        monthlyData.reduce(0) { $0 + $1.pageCount }
    }

    private var totalYearBooks: Int {
        monthlyData.reduce(0) { $0 + $1.bookCount }
    }

    // Top Authors
    private var topAuthorsData: [(name: String, count: Int)] {
        var counts = [String: Int]()
        for book in books {
            for author in book.authors {
                let trimmed = author.trimmingCharacters(in: .whitespaces)
                if !trimmed.isEmpty {
                    counts[trimmed, default: 0] += 1
                }
            }
        }
        return counts.map { (name: $0.key, count: $0.value) }
            .sorted { $0.count > $1.count }
            .prefix(5)
            .map { $0 }
    }

    // Top Publishers
    private var topPublishersData: [(name: String, count: Int)] {
        var counts = [String: Int]()
        for book in books {
            if let p = book.publisher?.trimmingCharacters(in: .whitespaces), !p.isEmpty {
                counts[p, default: 0] += 1
            }
        }
        return counts.map { (name: $0.key, count: $0.value) }
            .sorted { $0.count > $1.count }
            .prefix(5)
            .map { $0 }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppSpacing.lg) {

                    // ─── Metric & Year Bar ───────────────────────────────────────
                    HStack {
                        Picker("Metrik", selection: $chartMetric) {
                            ForEach(ChartMetric.allCases) { metric in
                                Text(metric.rawValue).tag(metric)
                            }
                        }
                        .pickerStyle(.segmented)

                        Menu {
                            ForEach(availableYears, id: \.self) { year in
                                Button {
                                    withAnimation { selectedYear = year }
                                } label: {
                                    HStack {
                                        Text(String(year))
                                        if selectedYear == year {
                                            Image(systemName: "checkmark")
                                        }
                                    }
                                }
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Text(String(selectedYear))
                                    .font(.subheadline.bold())
                                Image(systemName: "chevron.down")
                                    .font(.caption2.bold())
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Color.indigo.opacity(0.12))
                            .foregroundStyle(.indigo)
                            .clipShape(Capsule())
                        }
                    }
                    .padding(.horizontal, AppSpacing.sm)

                    // ─── Summary Quick Stats ───────────────────────────────────
                    HStack(spacing: 12) {
                        statBox(title: "Okunan Kitap", value: "\(totalYearBooks)", icon: "books.vertical.fill", color: .indigo)
                        statBox(title: "Okunan Sayfa", value: "\(totalYearPages)", icon: "book.pages.fill", color: .purple)
                        statBox(title: "Ort. Sayfa / Kitap", value: totalYearBooks > 0 ? "\(totalYearPages / totalYearBooks)" : "0", icon: "chart.bar.fill", color: .teal)
                    }

                    // ─── Daily Reading Streak Heatmap ─────────────────────────
                    ReadingHeatmapView()

                    // ─── Interactive Monthly Bar Chart Card ────────────────────
                    VStack(alignment: .leading, spacing: AppSpacing.md) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(chartMetric == .books ? "Aylık Kitap Sayısı" : "Aylık Okunan Sayfa")
                                    .font(.headline)
                                Text(chartStyle == .bar ? "Detayları görmek için bir çubuğa dokunun." : "Aylık değişim ve eğilim çizgisi.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Picker("Grafik Türü", selection: $chartStyle) {
                                ForEach(DetailedChartStyle.allCases) { style in
                                    Text(style.rawValue).tag(style)
                                }
                            }
                            .pickerStyle(.segmented)
                            .frame(width: 140)
                        }

                        Chart(monthlyData, id: \.monthIndex) { item in
                            let value = chartMetric == .books ? item.bookCount : item.pageCount
                            if chartStyle == .bar {
                                BarMark(
                                    x: .value("Ay", item.shortName),
                                    y: .value(chartMetric.rawValue, value)
                                )
                                .foregroundStyle(
                                    selectedMonthName == item.shortName
                                        ? LinearGradient(colors: [.purple, .indigo], startPoint: .bottom, endPoint: .top)
                                        : (chartMetric == .books
                                            ? LinearGradient(colors: [.indigo.opacity(0.8), .indigo.opacity(0.4)], startPoint: .bottom, endPoint: .top)
                                            : LinearGradient(colors: [.purple.opacity(0.8), .purple.opacity(0.4)], startPoint: .bottom, endPoint: .top))
                                )
                                .cornerRadius(6)
                            } else {
                                AreaMark(
                                    x: .value("Ay", item.shortName),
                                    y: .value(chartMetric.rawValue, value)
                                )
                                .foregroundStyle(
                                    LinearGradient(
                                        colors: [
                                            (chartMetric == .books ? Color.indigo : Color.purple).opacity(0.35),
                                            (chartMetric == .books ? Color.indigo : Color.purple).opacity(0.02)
                                        ],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                                .interpolationMethod(.catmullRom)

                                LineMark(
                                    x: .value("Ay", item.shortName),
                                    y: .value(chartMetric.rawValue, value)
                                )
                                .foregroundStyle(chartMetric == .books ? Color.indigo : Color.purple)
                                .lineStyle(StrokeStyle(lineWidth: 3))
                                .interpolationMethod(.catmullRom)

                                PointMark(
                                    x: .value("Ay", item.shortName),
                                    y: .value(chartMetric.rawValue, value)
                                )
                                .foregroundStyle(selectedMonthName == item.shortName ? .primary : (chartMetric == .books ? Color.indigo : Color.purple))
                            }
                        }
                        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: chartStyle)
                        .frame(height: 220)
                        .chartYAxis {
                            AxisMarks(position: .leading)
                        }
                        .chartXSelection(value: $selectedMonthName)
                        .padding(.vertical, 8)

                        // ── Selected Month Detail Box ────────────────────────
                        if let selectedShort = selectedMonthName,
                           let selectedData = monthlyData.first(where: { $0.shortName == selectedShort }) {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Text("\(selectedData.monthName) \(String(selectedYear))")
                                        .font(.subheadline.bold())
                                        .foregroundStyle(.indigo)
                                    Spacer()
                                    Text("\(selectedData.bookCount) kitap • \(selectedData.pageCount) sayfa")
                                        .font(.caption.bold())
                                        .foregroundStyle(.secondary)
                                }

                                if selectedData.books.isEmpty {
                                    Text("Bu ay henüz tamamlanmış bir kitap bulunmuyor.")
                                        .font(.caption)
                                        .foregroundStyle(.tertiary)
                                        .italic()
                                } else {
                                    VStack(spacing: 8) {
                                        ForEach(selectedData.books) { book in
                                            HStack(spacing: 10) {
                                                Image(systemName: "checkmark.circle.fill")
                                                    .foregroundStyle(.green)
                                                    .font(.caption)
                                                VStack(alignment: .leading, spacing: 2) {
                                                    Text(book.title)
                                                        .font(.caption.bold())
                                                        .lineLimit(1)
                                                    if !book.authors.isEmpty {
                                                        Text(book.authors.joined(separator: ", "))
                                                            .font(.caption2)
                                                            .foregroundStyle(.secondary)
                                                            .lineLimit(1)
                                                    }
                                                }
                                                Spacer()
                                                if let pages = book.pageCount {
                                                    Text("\(pages) sayfa")
                                                        .font(.caption2.bold())
                                                        .foregroundStyle(.indigo)
                                                }
                                            }
                                            .padding(8)
                                            .background(Color(.tertiarySystemGroupedBackground))
                                            .cornerRadius(8)
                                        }
                                    }
                                }
                            }
                            .padding(AppSpacing.md)
                            .background(
                                RoundedRectangle(cornerRadius: 14)
                                    .fill(Color.indigo.opacity(0.08))
                            )
                            .transition(.scale.combined(with: .opacity))
                        }
                    }
                    .appCardStyle()

                    // ─── Top Authors Chart ──────────────────────────────────────
                    if !topAuthorsData.isEmpty {
                        VStack(alignment: .leading, spacing: AppSpacing.md) {
                            HStack {
                                Label("En Çok Okunan Yazarlar", systemImage: "person.2.fill")
                                    .font(.headline)
                                Spacer()
                            }

                            Chart(topAuthorsData, id: \.name) { item in
                                BarMark(
                                    x: .value("Kitap Sayısı", item.count),
                                    y: .value("Yazar", item.name)
                                )
                                .foregroundStyle(LinearGradient(colors: [.teal, .blue], startPoint: .leading, endPoint: .trailing))
                                .cornerRadius(4)
                            }
                            .frame(height: CGFloat(topAuthorsData.count * 36 + 20))
                        }
                        .appCardStyle()
                    }

                    // ─── Top Publishers Ranking Card ────────────────────────────
                    if !topPublishersData.isEmpty {
                        VStack(alignment: .leading, spacing: AppSpacing.md) {
                            HStack {
                                Label("En Çok Okunan Yayınevleri", systemImage: "building.2.fill")
                                    .font(.headline)
                                Spacer()
                            }

                            let maxCount = topPublishersData.map(\.count).max() ?? 1

                            VStack(spacing: 12) {
                                ForEach(Array(topPublishersData.enumerated()), id: \.element.name) { index, item in
                                    VStack(alignment: .leading, spacing: 6) {
                                        HStack {
                                            Text("#\(index + 1)")
                                                .font(.caption.bold())
                                                .foregroundStyle(index == 0 ? .orange : (index == 1 ? .indigo : .secondary))
                                                .frame(width: 24, alignment: .leading)

                                            Text(item.name)
                                                .font(.subheadline.weight(.medium))
                                                .foregroundStyle(.primary)
                                                .lineLimit(1)

                                            Spacer()

                                            Text("\(item.count) kitap")
                                                .font(.caption.bold())
                                                .foregroundStyle(.secondary)
                                        }

                                        GeometryReader { geo in
                                            let ratio = CGFloat(item.count) / CGFloat(maxCount)
                                            ZStack(alignment: .leading) {
                                                Capsule()
                                                    .fill(Color(.tertiarySystemGroupedBackground))
                                                    .frame(height: 8)

                                                Capsule()
                                                    .fill(
                                                        LinearGradient(
                                                            colors: [.orange, .purple],
                                                            startPoint: .leading,
                                                            endPoint: .trailing
                                                        )
                                                    )
                                                    .frame(width: max(16, geo.size.width * ratio), height: 8)
                                            }
                                        }
                                        .frame(height: 8)
                                    }
                                }
                            }
                        }
                        .appCardStyle()
                    }

                }
                .padding(AppSpacing.md)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Detaylı Okuma Analizi")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kapat") { dismiss() }
                }
            }
            .logViewAppearance("DetailedAnalyticsSheet")
        }
    }

    private func statBox(title: String, value: String, icon: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top, spacing: 4) {
                Image(systemName: icon)
                    .font(.caption2.bold())
                    .foregroundStyle(color)
                    .padding(.top, 1)
                Text(title)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                    .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 0)
            Text(value)
                .font(.headline.bold())
                .foregroundStyle(.primary)
        }
        .frame(maxWidth: .infinity, minHeight: 68, alignment: .topLeading)
        .padding(.horizontal, 10)
        .padding(.vertical, 10)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}
