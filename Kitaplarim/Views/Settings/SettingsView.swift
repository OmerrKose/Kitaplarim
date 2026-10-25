//
//  SettingsView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 19.02.2026.
//

import SwiftUI
import SwiftData
import PhotosUI

struct SettingsView: View {
    @AppStorage("appColorScheme") private var colorSchemeRaw: String = "system"
    @AppStorage("profileName") private var profileName: String = "Kitaplığım"
    @AppStorage("profileAvatarBase64") private var profileAvatarBase64: String = ""
    @AppStorage("profileIconName") private var profileIconName: String = "books.vertical.fill"
    @AppStorage("profileIconColor") private var profileIconColorName: String = "indigo"
    @AppStorage("backend_host") private var backendHost: String = "192.168.1.200"
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var isManualSyncing = false
    @State private var syncService = LibrarySyncService.shared
    @AppStorage("developerModeUnlocked") private var developerModeUnlocked: Bool = false
    @State private var developerTapCount: Int = 0

    private var shouldShowDeveloperServerSection: Bool {
        #if DEBUG
        return true
        #else
        return developerModeUnlocked
        #endif
    }
    @State private var showingDeleteAlert = false
    @State private var toast: ToastMessage? = nil
    @State private var showIconPicker = false
    @State private var isEditingName = false
    @State private var editedName = ""
    @State private var showCustomizeDashboard = false

    // PhotosPicker
    @State private var showPhotoPicker = false
    @State private var photoItem: PhotosPickerItem?

    @FocusState private var nameFieldFocused: Bool

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }
    private var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }

    @State private var profileImage: UIImage? = nil

    private var accentColor: Color {
        Color.named(profileIconColorName) ?? .indigo
    }

    private var preferredColorScheme: ColorScheme? {
        switch colorSchemeRaw {
        case "light": return .light
        case "dark":  return .dark
        default:      return nil
        }
    }

    private enum SettingsDestination: Hashable {
        case cloudSync
        case importExport
    }
    var body: some View {
        NavigationStack {
            List {

                // ─── Profile ──────────────────────────────────────
                Section {
                    HStack(spacing: 16) {
                        // Avatar — tap opens a Menu anchored to the avatar
                        Menu {
                            // Fix 6: PhotosPicker'ı Menu label'ı içinde değil, button trigger olarak kullan
                            Button {
                                showPhotoPicker = true
                            } label: {
                                Label("Fotoğraflardan Seç", systemImage: "photo.on.rectangle.angled")
                            }
                            Button { showIconPicker = true } label: {
                                Label("İkon & Renk Seç", systemImage: "paintpalette")
                            }
                            if !profileAvatarBase64.isEmpty {
                                Button(role: .destructive) {
                                    profileAvatarBase64 = ""
                                } label: {
                                    Label("Fotoğrafı Kaldır", systemImage: "trash")
                                }
                            }
                        } label: {
                            avatarView
                        }

                        // Fix 7 & 9: İsim düzenleme — görsel edit modu + Done butonu
                        if isEditingName {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 8) {
                                    TextField("İsim", text: $editedName)
                                        .font(.title3.bold())
                                        .autocorrectionDisabled()
                                        .focused($nameFieldFocused)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(
                                            RoundedRectangle(cornerRadius: 8)
                                                .stroke(accentColor, lineWidth: 1.5)
                                                .background(
                                                    RoundedRectangle(cornerRadius: 8)
                                                        .fill(accentColor.opacity(0.06))
                                                )
                                        )
                                        // Fix 9: klavye Done ile kaydeder
                                        .onSubmit { commitName() }
                                        .toolbar {
                                            ToolbarItemGroup(placement: .keyboard) {
                                                Spacer()
                                                Button("Bitti") { commitName() }
                                                    .fontWeight(.semibold)
                                            }
                                        }

                                    // Kaydet butonu
                                    Button {
                                        commitName()
                                    } label: {
                                        Image(systemName: "checkmark.circle.fill")
                                            .font(.title2)
                                            .foregroundStyle(accentColor)
                                    }
                                    .buttonStyle(.plain)

                                    // İptal butonu
                                    Button {
                                        isEditingName = false
                                        nameFieldFocused = false
                                    } label: {
                                        Image(systemName: "xmark.circle.fill")
                                            .font(.title2)
                                            .foregroundStyle(.secondary)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .onAppear {
                                editedName = profileName
                                nameFieldFocused = true
                            }
                        } else {
                            VStack(alignment: .leading, spacing: 4) {
                                Button {
                                    editedName = profileName
                                    isEditingName = true
                                } label: {
                                    HStack(spacing: 4) {
                                        Text(profileName).font(.title3.bold()).foregroundStyle(.primary)
                                        Image(systemName: "pencil").font(.caption).foregroundStyle(.secondary)
                                    }
                                }
                                .buttonStyle(.plain)
                                Text("Kişisel Okuma Takipçisi").font(.subheadline).foregroundStyle(.secondary)
                            }
                        }
                    }
                    .padding(.vertical, 8)
                }
                .listRowBackground(Color.clear)

                // ─── Appearance ───────────────────────────────────
                Section("Görünüm") {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Tema", systemImage: "paintbrush.fill").font(.body)
                        HStack(spacing: 10) {
                            themeOption(id: "system", icon: "sparkles",    label: "Sistem")
                            themeOption(id: "light",  icon: "sun.max",     label: "Açık")
                            themeOption(id: "dark",   icon: "moon.stars",  label: "Koyu")
                        }
                    }
                    .padding(.vertical, 6)

                    Button {
                        showCustomizeDashboard = true
                    } label: {
                        HStack(spacing: AppSpacing.sm) {
                            Image(systemName: "slider.horizontal.3")
                                .foregroundStyle(AppColors.primary)
                                .frame(width: 28)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Ana Sayfayı Düzenle")
                                    .fontWeight(.medium)
                                    .foregroundStyle(AppColors.textPrimary)
                                Text("Bölüm sıralaması, görünürlük ve başlık")
                                    .font(.caption)
                                    .foregroundStyle(AppColors.textSecondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(AppTypography.captionSmall)
                                .foregroundStyle(AppColors.textTertiary)
                        }
                        .padding(.vertical, 2)
                    }
                    .buttonStyle(.plain)
                }

                // ─── Data Management ──────────────────────────────
                Section {
                    NavigationLink(value: SettingsDestination.cloudSync) {
                        HStack {
                            Image(systemName: "icloud.fill")
                                .foregroundStyle(.blue)
                                .frame(width: 28)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("iCloud & Senkronizasyon")
                                    .fontWeight(.medium)
                                Text("Bulut durumu, tam yedekleme & geri yükleme")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                    }

                    NavigationLink(value: SettingsDestination.importExport) {
                        HStack {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .foregroundStyle(.indigo)
                                .frame(width: 28)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Yedekleme & İçe Aktarma")
                                    .fontWeight(.medium)
                                Text("Goodreads CSV & Kütüphane Yedeği")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                    }

                    Button(role: .destructive) {
                        showingDeleteAlert = true
                    } label: {
                        HStack {
                            Image(systemName: "trash.fill")
                                .foregroundStyle(.red)
                                .frame(width: 28)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Tüm Kitapları Sil")
                                    .fontWeight(.medium)
                                    .foregroundStyle(.red)
                                Text("Kütüphanedeki tüm kitap ve alıntı verilerini sıfırlar")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                    }
                } header: {
                    Text("Veri Yönetimi")
                } footer: {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "lock.shield.fill")
                            .foregroundStyle(.indigo)
                            .font(.caption)
                        Text("Tüm kitaplarınız, listeleriniz ve okuma ilerlemeniz cihazınızda yerel ve CloudKit ile iCloud hesabınızda güvenle saklanır.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 4)
                }

                // ─── Backend Server (Developer Only) ──────────────
                if shouldShowDeveloperServerSection {
                    Section {
                        HStack(spacing: 12) {
                            Image(systemName: "server.rack")
                                .foregroundStyle(.indigo)
                                .frame(width: 28)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Sunucu Adresi (IP)")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                TextField("192.168.1.200", text: $backendHost)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .textInputAutocapitalization(.never)
                                    .autocorrectionDisabled()
                                    .keyboardType(.numbersAndPunctuation)
                            }
                        }

                        HStack(spacing: 12) {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .foregroundStyle(.indigo)
                                .frame(width: 28)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Senkronizasyon")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                Text(syncService.status.displayText)
                                    .font(.caption)
                                    .foregroundStyle(syncService.isOnline ? Color.secondary : Color.orange)
                            }
                            Spacer()
                            if syncService.status == .syncing || isManualSyncing {
                                ProgressView()
                                    .controlSize(.small)
                            } else {
                                Button("Şimdi Eşitle") {
                                    performManualSync()
                                }
                                .font(.caption.bold())
                                .buttonStyle(.bordered)
                                .tint(.indigo)
                                .disabled(!syncService.isOnline || isManualSyncing)
                            }
                        }
                    } header: {
                        Text("Katalog Sunucusu (Sadece Geliştirici)")
                    } footer: {
                        Text("Bu bölüm yalnızca geliştirici modunda görünür; son kullanıcılara gösterilmez.")
                    }
                }

                // ─── About ────────────────────────────────────────
                Section("Hakkında") {
                    infoRow("info.circle", .blue, "Sürüm",     appVersion)
                    infoRow("hammer",      .gray, "Build",      buildNumber)
                    infoRow("heart.fill",  .pink, "Geliştirici", "Ömer Köse")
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
                            .frame(width: 32, height: 32)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Kapat")
                }
            }
            .logViewAppearance("SettingsView")
            .presentationDragIndicator(.visible)
            .alert("Tüm Kitaplar Silinsin mi?", isPresented: $showingDeleteAlert) {
                Button("İptal", role: .cancel) { }
                Button("Sil", role: .destructive) { 
                    deleteAllBooks() 
                }
            } message: {
                Text("Tüm kütüphanenizi silmek istediğinizden emin misiniz? Bu işlem geri alınamaz.")
            }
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
            }
            .sheet(isPresented: $showCustomizeDashboard) {
                CustomizeDashboardSheetView()
            }
            .photosPicker(isPresented: $showPhotoPicker, selection: $photoItem, matching: .images)
            .onChange(of: photoItem) { _, newItem in
                Task {
                    if let data = try? await newItem?.loadTransferable(type: Data.self),
                       let ui = UIImage(data: data),
                       // TODO: Migrate to file-based storage for better performance
                       let compressed = ui.jpegData(compressionQuality: 0.5) {
                        await MainActor.run {
                            profileAvatarBase64 = compressed.base64EncodedString()
                            photoItem = nil  // Reset for next selection
                        }
                    }
                }
            }
            .toast($toast)
        }
        .blockingLoading(isManualSyncing)
        .onAppear {
            updateProfileImage(from: profileAvatarBase64)
        }
        .onChange(of: profileAvatarBase64) { _, newBase64 in
            updateProfileImage(from: newBase64)
        }
        .onChange(of: colorSchemeRaw) { _, newVal in
            ThemeManager.applyTheme(newVal)
        }
    }

    // MARK: - Commit name edit

    private func commitName() {
        let trimmed = editedName.trimmingCharacters(in: .whitespaces)
        if !trimmed.isEmpty {
            profileName = trimmed
        }
        isEditingName = false
        nameFieldFocused = false
    }

    // MARK: - Avatar

    var avatarView: some View {
        ZStack {
            if let img = profileImage {
                Image(uiImage: img)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 68, height: 68)
                    .clipShape(Circle())
            } else {
                Circle()
                    .fill(LinearGradient(
                        colors: [accentColor, accentColor.opacity(0.6)],
                        startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 68, height: 68)
                Image(systemName: profileIconName)
                    .font(.system(size: 28, weight: .medium))
                    .foregroundStyle(.white)
            }
            // edit badge
            Circle()
                .fill(Color(.systemBackground))
                .frame(width: 20, height: 20)
                .overlay { Image(systemName: "pencil").font(.system(size: 9, weight: .bold)).foregroundStyle(.secondary) }
                .offset(x: 22, y: 22)
        }
    }

    // MARK: - Actions

    private func deleteAllBooks() {
        do {
            let fetchedBooks = try modelContext.fetch(FetchDescriptor<Book>())
            for book in fetchedBooks {
                LibrarySyncService.shared.recordDeletion(bookId: book.id)
                modelContext.delete(book)
            }
            try modelContext.save()
            toast = ToastMessage(message: "Tüm kitaplar silindi", type: .warning)
        } catch {
            toast = ToastMessage(message: "Kitaplar silinirken hata oluştu: \(error.localizedDescription)", type: .error)
        }
    }

    private func performManualSync() {
        guard !isManualSyncing else { return }
        isManualSyncing = true
        Task { @MainActor in
            defer {
                isManualSyncing = false
            }
            do {
                let fetchedBooks = try modelContext.fetch(FetchDescriptor<Book>())
                await syncService.sync(books: fetchedBooks, context: modelContext)
                switch syncService.status {
                case .synced:
                    toast = ToastMessage(message: "Katalog ile senkronize edildi", type: .success)
                case .error(let msg):
                    toast = ToastMessage(message: "Senkronizasyon hatası: \(msg)", type: .error)
                case .offline:
                    toast = ToastMessage(message: "İnternet bağlantısı yok", type: .warning)
                default:
                    break
                }
            } catch {
                toast = ToastMessage(message: "Kitaplar okunamadı: \(error.localizedDescription)", type: .error)
            }
        }
    }

    private func updateProfileImage(from base64: String) {
        guard !base64.isEmpty,
              let data = Data(base64Encoded: base64) else {
            profileImage = nil
            return
        }
        profileImage = UIImage(data: data)
    }

    // MARK: - Theme Option

    @ViewBuilder
    private func themeOption(id: String, icon: String, label: String) -> some View {
        let isSelected = colorSchemeRaw == id
        Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                colorSchemeRaw = id
            }
        } label: {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundStyle(isSelected ? Color.white : AppColors.primaryText)
                Text(label)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(isSelected ? Color.white : AppColors.secondaryText)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(isSelected ? AppColors.accent : Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous)
                    .stroke(isSelected ? Color.clear : AppColors.separator.opacity(0.35), lineWidth: 0.5)
            )
        }
        .buttonStyle(.plain)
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

