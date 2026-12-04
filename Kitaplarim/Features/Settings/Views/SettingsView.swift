//
//  SettingsView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 19.02.2026.
//

import SwiftUI

struct SettingsView: View {
    @AppStorage("profileIconName") private var profileIconName: String = "books.vertical.fill"
    @AppStorage("profileIconColor") private var profileIconColorName: String = "library"
    @Environment(\.dismiss) private var dismiss

    @AppStorage("developerModeUnlocked") private var developerModeUnlocked: Bool = false
    @State private var developerTapCount: Int = 0
    @State private var isManualSyncing = false

    private var shouldShowDeveloperServerSection: Bool {
        #if DEBUG
        return true
        #else
        return developerModeUnlocked
        #endif
    }

    @State private var toast: ToastMessage? = nil
    @State private var showIconPicker = false
    @State private var showCustomizeDashboard = false

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }
    private var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }

    private enum SettingsDestination: Hashable {
        case cloudSync
        case importExport
    }

    var body: some View {
        NavigationStack {
            List {
                Group {
                // ─── Profile / Avatar ─────────────────────────────
                SettingsAvatarEditorSection(showIconPicker: $showIconPicker)

                // ─── Appearance / Theme ────────────────────────────
                SettingsThemePickerSection(showCustomizeDashboard: $showCustomizeDashboard)

                // ─── Reading Goals & Reminders ─────────────────────
                SettingsReadingGoalsSection()

                // ─── Data Management ──────────────────────────────
                Section {
                    NavigationLink(value: SettingsDestination.cloudSync) {
                        HStack {
                            Image(systemName: "externaldrive.fill")
                                .foregroundStyle(AppColors.primary)
                                .frame(width: 28)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Yedekleme")
                                    .fontWeight(.medium)
                                Text("Yedek al, geri yükle")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                    }

                    NavigationLink(value: SettingsDestination.importExport) {
                        HStack {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .foregroundStyle(AppColors.primary)
                                .frame(width: 28)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("İçe & Dışa Aktarma")
                                    .fontWeight(.medium)
                                Text("Goodreads ve Excel dosyaları")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                    }

                    SettingsDataPurgeSection(toast: $toast)
                } header: {
                    Text("Veri Yönetimi")
                } footer: {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "lock.shield.fill")
                            .foregroundStyle(AppColors.primary)
                            .font(.caption)
                        Text("Kitaplığın bu cihazda saklanır ve Kitaplarım sunucusuyla eşitlenir.")
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 4)
                }

                // ─── Backend Server (Developer Only) ──────────────
                if shouldShowDeveloperServerSection {
                    SettingsSyncHealthSection(
                        isManualSyncing: $isManualSyncing,
                        toast: $toast
                    )
                }

                // ─── About ────────────────────────────────────────
                Section("Hakkında") {
                    infoRow("info.circle", AppColors.primary, "Sürüm",     appVersion)
                    infoRow("hammer",      AppColors.textSecondary, "Build",      buildNumber)
                    infoRow("heart.fill",  AppColors.brass, "Geliştirici", "Ömer Köse")
                        .contentShape(Rectangle())
                        .onTapGesture {
                            developerTapCount += 1
                            if developerTapCount >= 5 {
                                developerModeUnlocked.toggle()
                                developerTapCount = 0
                                HapticManager.notification(.success)
                            }
                        }
                }
                }
                // Warm card rows instead of the cool system gray.
                .listRowBackground(AppColors.card)
            }
            .paperListBackground()
            .navigationTitle("Ayarlar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(AppColors.textSecondary)
                            .frame(minWidth: 44, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Kapat")
                }
            }
            .logViewAppearance("SettingsView")
            .presentationDragIndicator(.visible)
            .navigationDestination(for: SettingsDestination.self) { destination in
                switch destination {
                case .cloudSync:
                    CloudSyncSettingsView()
                case .importExport:
                    ImportExportView()
                }
            }
            .sheet(isPresented: $showIconPicker) {
                IconColorPickerSheet(iconName: $profileIconName, colorName: $profileIconColorName)
                    .appColorScheme()
            }
            .sheet(isPresented: $showCustomizeDashboard) {
                CustomizeDashboardSheetView()
                    .appColorScheme()
            }
            .toast($toast)
        }
        .appColorScheme()
        .blockingLoading(isManualSyncing)
    }

    // MARK: - Row Helpers

    private func infoRow(_ icon: String, _ color: Color, _ label: String, _ value: String) -> some View {
        HStack {
            Image(systemName: icon).foregroundStyle(color).frame(width: 28)
            Text(label)
            Spacer()
            Text(value).foregroundStyle(.secondary)
        }
    }
}
