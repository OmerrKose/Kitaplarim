//
//  SettingsView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 19.02.2026.
//

import SwiftUI
import SwiftData

struct SettingsView: View {
    @AppStorage("appColorScheme") private var colorSchemeRaw: String = "system"
    @Query private var books: [Book]

    private var totalBooks:   Int { books.count }
    private var readBooks:    Int { books.filter { $0.status == .read }.count }
    private var readingBooks: Int { books.filter { $0.status == .reading }.count }
    private var wantBooks:    Int { totalBooks - readBooks - readingBooks }

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }
    private var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }

    var body: some View {
        NavigationStack {
            List {
                // Profile header
                Section {
                    HStack(spacing: 16) {
                        ZStack {
                            Circle()
                                .fill(LinearGradient(colors: [.indigo, .purple],
                                                     startPoint: .topLeading,
                                                     endPoint: .bottomTrailing))
                                .frame(width: 64, height: 64)
                            Text("📚").font(.system(size: 30))
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            Text("My Library").font(.title3.bold())
                            Text("Personal Reading Tracker")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 8)
                }
                .listRowBackground(Color.clear)

                // Reading stats
                Section("Statistics") {
                    NavigationLink(destination: StatDetailView(status: nil)) {
                        statRow("books.vertical.fill", .indigo, "Total Books", "\(totalBooks)")
                    }
                    NavigationLink(destination: StatDetailView(status: .read)) {
                        statRow("checkmark.circle.fill", .green, "Read", "\(readBooks)")
                    }
                    NavigationLink(destination: StatDetailView(status: .reading)) {
                        statRow("book.fill", .blue, "Reading", "\(readingBooks)")
                    }
                    NavigationLink(destination: StatDetailView(status: .wantToRead)) {
                        statRow("bookmark.fill", .orange, "Want to Read", "\(wantBooks)")
                    }
                }

                // Appearance
                Section("Appearance") {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Theme", systemImage: "paintbrush.fill")
                            .font(.body)
                        HStack(spacing: 10) {
                            themeOption(id: "system", icon: "sparkles", label: "System")
                            themeOption(id: "light",  icon: "sun.max",  label: "Light")
                            themeOption(id: "dark",   icon: "moon.stars", label: "Dark")
                        }
                    }
                    .padding(.vertical, 6)
                }

                // App info
                Section("About") {
                    infoRow("info.circle", .blue, "Version", appVersion)
                    infoRow("hammer",      .gray, "Build",   buildNumber)
                    infoRow("heart.fill",  .pink, "Developer", "Ömer Köse")
                }
            }
            .navigationTitle("Settings")
        }
    }

    // MARK: - Theme Option Card

    @ViewBuilder
    private func themeOption(id: String, icon: String, label: LocalizedStringKey) -> some View {
        let isSelected = colorSchemeRaw == id
        Button {
            colorSchemeRaw = id
        } label: {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundStyle(isSelected ? .white : .primary)
                Text(label)
                    .font(.caption.bold())
                    .foregroundStyle(isSelected ? .white : .secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(isSelected
                ? LinearGradient(colors: [.indigo, .purple],
                                 startPoint: .topLeading,
                                 endPoint: .bottomTrailing)
                : LinearGradient(colors: [Color(.secondarySystemGroupedBackground),
                                          Color(.secondarySystemGroupedBackground)],
                                 startPoint: .topLeading,
                                 endPoint: .bottomTrailing))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color.clear : Color(.separator), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.2), value: colorSchemeRaw)
    }

    // MARK: - Row Helpers

    private func statRow(_ icon: String, _ color: Color, _ label: LocalizedStringKey, _ value: String) -> some View {
        HStack {
            Image(systemName: icon).foregroundStyle(color).frame(width: 28)
            Text(label)
            Spacer()
            Text(value).foregroundStyle(.secondary).fontWeight(.medium)
        }
    }

    private func infoRow(_ icon: String, _ color: Color, _ label: LocalizedStringKey, _ value: String) -> some View {
        HStack {
            Image(systemName: icon).foregroundStyle(color).frame(width: 28)
            Text(label)
            Spacer()
            Text(value).foregroundStyle(.secondary)
        }
    }
}
