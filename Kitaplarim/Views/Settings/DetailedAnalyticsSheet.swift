//
//  DetailedAnalyticsSheet.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 28.08.2026.
//

import SwiftUI
import SwiftData
import Charts

struct DetailedAnalyticsSheet: View {
    @Query private var books: [Book]
    @Environment(\.dismiss) private var dismiss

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

    // Monthly breakdown data
    private var monthlyData: [(monthIndex: Int, monthName: String, shortName: String, count: Int, books: [Book])] {
        let cal = Calendar.current
        return (1...12).map { month in
            let monthBooks = readBooksInYear.filter { b in
                guard let d = b.finishedDate else { return false }
                return cal.component(.month, from: d) == month
            }
            let name = monthNames[month - 1]
            return (monthIndex: month, monthName: name, shortName: String(name.prefix(3)), count: monthBooks.count, books: monthBooks)
        }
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

                    // ─── Year Selector Menu Button ───────────────────────────────
                    HStack {
                        Text("İnceleme Yılı")
                            .font(.headline)
                            .foregroundStyle(.primary)
                        Spacer()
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
                            HStack(spacing: 6) {
                                Text(String(selectedYear))
                                    .font(.subheadline.bold())
                                Image(systemName: "chevron.down")
                                    .font(.caption.bold())
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(Color.indigo.opacity(0.12))
                            .foregroundStyle(.indigo)
                            .clipShape(Capsule())
                        }
                    }
                    .padding(.horizontal, AppSpacing.sm)

                    // ─── Interactive Monthly Bar Chart Card ────────────────────
                    VStack(alignment: .leading, spacing: AppSpacing.md) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Aylık Okuma İncelemesi")
                                .font(.headline)
                            Text("Detayları ve o ay okunan kitapları görmek için bir çubuğa dokunun.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Chart(monthlyData, id: \.monthIndex) { item in
                            BarMark(
                                x: .value("Ay", item.shortName),
                                y: .value("Kitap Sayısı", item.count)
                            )
                            .foregroundStyle(
                                selectedMonthName == item.shortName
                                    ? LinearGradient(colors: [.purple, .indigo], startPoint: .bottom, endPoint: .top)
                                    : LinearGradient(colors: [.indigo.opacity(0.7), .indigo.opacity(0.4)], startPoint: .bottom, endPoint: .top)
                            )
                            .cornerRadius(6)
                        }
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
                                    Text("\(selectedData.count) kitap tamamlandı")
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
                    .padding(AppSpacing.md)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color(.secondarySystemGroupedBackground))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color(.separator).opacity(0.5), lineWidth: 1)
                    )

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

                    // ─── Top Publishers Chart ────────────────────────────────────
                    if !topPublishersData.isEmpty {
                        VStack(alignment: .leading, spacing: AppSpacing.md) {
                            HStack {
                                Label("En Çok Okunan Yayınevleri", systemImage: "building.2.fill")
                                    .font(.headline)
                                Spacer()
                            }

                            Chart(topPublishersData, id: \.name) { item in
                                BarMark(
                                    x: .value("Kitap Sayısı", item.count),
                                    y: .value("Yayınevi", item.name)
                                )
                                .foregroundStyle(LinearGradient(colors: [.orange, .purple], startPoint: .leading, endPoint: .trailing))
                                .cornerRadius(4)
                            }
                            .frame(height: CGFloat(topPublishersData.count * 36 + 20))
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
}
