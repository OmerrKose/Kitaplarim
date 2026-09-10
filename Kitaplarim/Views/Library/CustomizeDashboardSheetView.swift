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
    case categoryLibrary = "categoryLibrary"
    case featuredQuote = "featuredQuote"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .currentlyReading: return "Şu An Okunanlar"
        case .readingGoals: return "Okuma Hedefi & Sayfa Özeti"
        case .categoryLibrary: return "Kütüphane Kitapları & Kategoriler"
        case .featuredQuote: return "Öne Çıkan Alıntı"
        }
    }

    var icon: String {
        switch self {
        case .currentlyReading: return "book.pages.fill"
        case .readingGoals: return "chart.bar.fill"
        case .categoryLibrary: return "books.vertical.fill"
        case .featuredQuote: return "quote.opening"
        }
    }
}

// MARK: - Customize Dashboard Sheet with Section Reordering & Toggles
struct CustomizeDashboardSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("profileName") private var profileName: String = "Kitaplığım"
    @AppStorage("showHomeReadingHero") private var showHomeReadingHero: Bool = true
    @AppStorage("showHomeGoalCard") private var showHomeGoalCard: Bool = false
    @AppStorage("showHomeCategoryLibrary") private var showHomeCategoryLibrary: Bool = true
    @AppStorage("showHomeQuoteCard") private var showHomeQuoteCard: Bool = false
    @AppStorage("homeSectionOrderJson") private var sectionOrderJson: String = ""

    @State private var sections: [HomeDashboardSection] = []

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(sections) { section in
                        HStack(spacing: 12) {
                            Image(systemName: section.icon)
                                .foregroundStyle(.indigo)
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
                    HStack {
                        Text("Başlık:")
                        TextField("Kitaplığım", text: $profileName)
                            .textFieldStyle(.roundedBorder)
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
            .environment(\.editMode, .constant(.active))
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
        if let data = sectionOrderJson.data(using: .utf8),
           let decoded = try? JSONDecoder().decode([HomeDashboardSection].self, from: data),
           !decoded.isEmpty {
            self.sections = decoded
        } else {
            self.sections = HomeDashboardSection.allCases
        }
    }

    private func saveSections() {
        if let data = try? JSONEncoder().encode(sections),
           let json = String(data: data, encoding: .utf8) {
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
            showHomeCategoryLibrary = true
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
        case .categoryLibrary:
            return $showHomeCategoryLibrary
        case .featuredQuote:
            return $showHomeQuoteCard
        }
    }
}
