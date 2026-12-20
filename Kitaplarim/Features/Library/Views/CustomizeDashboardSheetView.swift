//
//  CustomizeDashboardSheetView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.08.2026.
//

import SwiftUI

// MARK: - Modular Dashboard Sections
enum HomeDashboardSection: String, CaseIterable, Identifiable, Codable {
    case currentlyReading = "currentlyReading"
    case readingGoals = "readingGoals"
    case featuredQuote = "featuredQuote"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .currentlyReading: return "Şu An Okunanlar"
        case .readingGoals: return "Okuma Hedefi & Sayfa Özeti"
        case .featuredQuote: return "Öne Çıkan Alıntı"
        }
    }

    var icon: String {
        switch self {
        case .currentlyReading: return "book.pages.fill"
        case .readingGoals: return "chart.bar.fill"
        case .featuredQuote: return "quote.opening"
        }
    }

    /// Decodes the stored section order, skipping unknown legacy raw values (e.g. "bookShelf")
    /// and falling back to `allCases` when empty or invalid.
    static func order(fromJSON json: String) -> [HomeDashboardSection] {
        guard let data = json.data(using: .utf8),
              let rawValues = try? JSONDecoder().decode([String].self, from: data) else {
            return allCases
        }
        let decoded = rawValues.compactMap(HomeDashboardSection.init(rawValue:))
        return decoded.isEmpty ? allCases : decoded
    }

    /// Encodes a section order for storage in `homeSectionOrderJson`.
    static func json(for order: [HomeDashboardSection]) -> String? {
        guard let data = try? JSONEncoder().encode(order) else { return nil }
        return String(data: data, encoding: .utf8)
    }
}

// MARK: - Customize Dashboard Sheet with Section Reordering & Toggles
struct CustomizeDashboardSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("profileName") private var profileName: String = "Kitaplığım"
    @AppStorage("showHomeReadingHero") private var showHomeReadingHero: Bool = true
    @AppStorage("showHomeGoalCard") private var showHomeGoalCard: Bool = false
    @AppStorage("showHomeQuoteCard") private var showHomeQuoteCard: Bool = false
    @AppStorage("homeSectionOrderJson") private var sectionOrderJson: String = ""

    @State private var sections: [HomeDashboardSection] = []

    var body: some View {
        NavigationStack {
            List {
                Group {
                Section {
                    ForEach(sections) { section in
                        HStack(spacing: 12) {
                            Image(systemName: section.icon)
                                .foregroundStyle(AppColors.primary)
                                .frame(width: 24)

                            Text(section.title)
                                .font(.body)

                            Spacer()

                            Toggle("", isOn: binding(for: section))
                                .labelsHidden()
                        }
                    }
                    .onMove(perform: moveSection)
                } header: {
                    Text("Bölüm Sıralaması & Gösterim")
                } footer: {
                    Text("Bölümleri sağdaki tutamaçlardan sürükleyerek ana sayfadaki sıralarını dilediğiniz gibi değiştirebilirsiniz.")
                }

                Section("Kütüphane İsmi") {
                    HStack(spacing: 10) {
                        Text("Başlık:")
                            .foregroundStyle(AppColors.textSecondary)
                        TextField("Kitaplığım", text: $profileName)
                            .textFieldStyle(.plain)
                            .foregroundStyle(AppColors.textPrimary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(AppColors.secondarySurface)
                            .clipShape(RoundedRectangle(cornerRadius: AppRadius.field, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: AppRadius.field, style: .continuous)
                                    .strokeBorder(AppColors.border, lineWidth: 1)
                            )
                    }
                }

                Section {
                    Button(role: .destructive) {
                        resetToDefault()
                    } label: {
                        HStack {
                            Spacer()
                            Text("Varsayılan Düzeni Geri Yükle")
                            Spacer()
                        }
                    }
                }
                }
                // Warm card rows instead of the cool system gray.
                .listRowBackground(AppColors.card)
            }
            .environment(\.editMode, .constant(.active))
            .paperListBackground()
            .navigationTitle("Ana Sayfayı Özelleştir")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Bitti") { dismiss() }
                }
            }
            .onAppear {
                loadSections()
            }
        }
    }

    private func loadSections() {
        sections = HomeDashboardSection.order(fromJSON: sectionOrderJson)
    }

    private func saveSections() {
        if let json = HomeDashboardSection.json(for: sections) {
            sectionOrderJson = json
        }
    }

    private func moveSection(from source: IndexSet, to destination: Int) {
        sections.move(fromOffsets: source, toOffset: destination)
        saveSections()
        HapticManager.impact(.light)
    }

    private func resetToDefault() {
        withAnimation {
            sections = HomeDashboardSection.allCases
            showHomeReadingHero = true
            showHomeGoalCard = false
            showHomeQuoteCard = false
            saveSections()
        }
        HapticManager.notification(.warning)
    }

    private func binding(for section: HomeDashboardSection) -> Binding<Bool> {
        switch section {
        case .currentlyReading:
            return $showHomeReadingHero
        case .readingGoals:
            return $showHomeGoalCard
        case .featuredQuote:
            return $showHomeQuoteCard
        }
    }
}
