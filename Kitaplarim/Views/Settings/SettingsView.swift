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
                    statRow("books.vertical.fill", .indigo,  "Total Books", "\(totalBooks)")
                    statRow("checkmark.circle.fill", .green, "Read",        "\(readBooks)")
                    statRow("book.fill",             .blue,  "Reading",     "\(readingBooks)")
                    statRow("bookmark.fill",         .orange,"Want to Read","\(wantBooks)")
                }

                // Appearance
                Section("Appearance") {
                    HStack {
                        Label("Theme", systemImage: "paintbrush.fill")
                        Spacer()
                        Picker("Theme", selection: $colorSchemeRaw) {
                            Text("System").tag("system")
                            Text("Light").tag("light")
                            Text("Dark").tag("dark")
                        }
                        .pickerStyle(.menu)
                        .labelsHidden()
                    }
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
