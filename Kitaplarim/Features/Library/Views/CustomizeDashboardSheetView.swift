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
    case bookShelf = "bookShelf"
    case readingGoals = "readingGoals"
    case featuredQuote = "featuredQuote"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .currentlyReading: return "Şu An Okunanlar"
        case .bookShelf: return "Kitap Rafı"
        case .readingGoals: return "Okuma Hedefi & Sayfa Özeti"
        case .featuredQuote: return "Öne Çıkan Alıntı"
        }
    }

    var icon: String {
        switch self {
        case .currentlyReading: return "book.pages.fill"
        case .bookShelf: return "books.vertical.fill"
        case .readingGoals: return "chart.bar.fill"
        case .featuredQuote: return "quote.opening"
        }
    }

    /// Decodes the stored section order, falling back to the default order when missing or invalid.
    static func order(fromJSON json: String) -> [HomeDashboardSection] {
        guard let data = json.data(using: .utf8),
              let decoded = try? JSONDecoder().decode([HomeDashboardSection].self, from: data),
              !decoded.isEmpty else {
            return allCases
        }
        return decoded
    }

    /// Returns the decoded order with any newly added sections (e.g. `bookShelf`) merged in.
    static func effectiveOrder(fromJSON json: String) -> [HomeDashboardSection] {
        var list = order(fromJSON: json)
        for section in allCases where !list.contains(section) {
            if section == .bookShelf, let heroIdx = list.firstIndex(of: .currentlyReading) {
                list.insert(section, at: heroIdx + 1)
            } else {
                list.append(section)
            }
        }
        return list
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
    @AppStorage("showHomeBookShelf") private var showHomeBookShelf: Bool = true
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
        sections = HomeDashboardSection.effectiveOrder(fromJSON: sectionOrderJson)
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
            showHomeBookShelf = true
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
        case .bookShelf:
            return $showHomeBookShelf
        case .readingGoals:
            return $showHomeGoalCard
        case .featuredQuote:
            return $showHomeQuoteCard
        }
    }
}
