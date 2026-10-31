//
//  CloudSyncSettingsView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.08.2026.
//

import SwiftUI
import SwiftData
import CloudKit
import UniformTypeIdentifiers

struct CloudSyncSettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var books: [Book]
    @Query private var lists: [LibraryList]

    @State private var accountStatus: ICloudAccountStatus = .couldNotDetermine
    @State private var isCheckingStatus = true
    @State private var isCreatingBackup = false
    @State private var isRestoring = false
    @State private var showingFileImporter = false
    @State private var toast: ToastMessage? = nil

    @State private var backupShareURL: URL? = nil
    @State private var showShareSheet = false
    @State private var availableBackups: [URL] = []
    @State private var restoreResultAlertText: String? = nil
    @State private var backupToDelete: URL? = nil

    @AppStorage("autoCloudBackupEnabled") private var autoCloudBackupEnabled = true

    private var lastBackupDateString: String {
        let ts = UserDefaults.standard.double(forKey: "lastSuccessfulBackupTimestamp")
        guard ts > 0 else { return "Henüz yedek alınmadı" }
        let date = Date(timeIntervalSince1970: ts)
        return date.appFormattedMedium
    }

    var body: some View {
        ScrollView {
            VStack(spacing: AppSpacing.lg) {

                // ─── Cloud Status Header Card ──────────────────────────────
                statusHeaderCard

                // ─── Backup Section Card ───────────────────────────────────
                backupSectionCard

                // ─── Restore Section Card ──────────────────────────────────
                restoreSectionCard

                // ─── Available Backups List Card with Deletion ─────────────
                if !availableBackups.isEmpty {
                    existingBackupsCard
                }

                // ─── Information Banner (Auto vs Manual + Test explanation) ─
                infoBannerCard

            }
            .padding(AppSpacing.md)
        }
        .background(AppColors.groupedBackground)
        .navigationTitle("iCloud & Senkronizasyon")
        .navigationBarTitleDisplayMode(.inline)
        .toast($toast)
        .onAppear {
            refreshState()
        }
        .fileImporter(
            isPresented: $showingFileImporter,
            allowedContentTypes: [UTType.json, UTType(filenameExtension: "kitaplarim") ?? .data],
            allowsMultipleSelection: false
        ) { result in
            handleFileImport(result)
        }
        .sheet(isPresented: $showShareSheet) {
            if let url = backupShareURL {
                ShareActivityView(activityItems: [url])
            }
        }
        .alert("Yedek Geri Yüklendi", isPresented: Binding(
            get: { restoreResultAlertText != nil },
            set: { if !$0 { restoreResultAlertText = nil } }
        )) {
            Button("Tamam", role: .cancel) { }
        } message: {
            if let text = restoreResultAlertText {
                Text(text)
            }
        }
        .alert("Yedeği Sil", isPresented: Binding(
            get: { backupToDelete != nil },
            set: { if !$0 { backupToDelete = nil } }
        )) {
            Button("İptal", role: .cancel) { backupToDelete = nil }
            Button("Sil", role: .destructive) {
                if let url = backupToDelete {
                    deleteBackup(url)
                    backupToDelete = nil
                }
            }
        } message: {
            if let url = backupToDelete {
                Text("\"\(url.lastPathComponent)\" dosyasını silmek istediğinize emin misiniz?")
            }
        }
        .logViewAppearance("CloudSyncSettingsView")
    }

    // MARK: - Status Header Card
    private var statusHeaderCard: some View {
        VStack(spacing: AppSpacing.md) {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(statusColor.opacity(0.12))
                        .frame(width: 54, height: 54)
                    Image(systemName: statusIcon)
                        .font(.title2.bold())
                        .foregroundStyle(statusColor)
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text("iCloud Durumu")
                            .font(.headline)
                        if isCheckingStatus {
                            ProgressView().scaleEffect(0.7)
                        }
                    }

                    Text(statusDescription)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }

            Divider()

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Kütüphane Verisi")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text("\(books.count) Kitap • \(lists.count) Liste")
                        .font(.caption.bold())
                        .foregroundStyle(.primary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("Son Manuel Yedek")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text(lastBackupDateString)
                        .font(.caption.bold())
                        .foregroundStyle(.indigo)
                }
            }
        }
        .appCardStyle()
    }

    // MARK: - Backup Section Card
    private var backupSectionCard: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            HStack {
                Label("Kütüphane Yedeği Al", systemImage: "arrow.down.doc.fill")
                    .font(.headline)
                    .foregroundStyle(.indigo)
                Spacer()
            }

            Text("Tüm kitaplarınızı, alıntılarınızı, etiketlerinizi ve özel listelerinizi içeren taşınabilir bir .kitaplarim yedek dosyası oluşturun.")
                .font(.caption)
                .foregroundStyle(.secondary)

            Toggle("iCloud Drive Otomatik Yedekleme", isOn: $autoCloudBackupEnabled)
                .font(.subheadline.bold())
                .tint(.indigo)

            Button {
                triggerCreateBackup()
            } label: {
                HStack {
                    if isCreatingBackup {
                        ProgressView().tint(.white)
                        Text("Yedek Oluşturuluyor...")
                    } else {
                        Image(systemName: "icloud.and.arrow.down")
                        Text("Şimdi Tam Yedek Oluştur (.kitaplarim)")
                    }
                }
                .font(.subheadline.bold())
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
            .tint(.indigo)
            .disabled(isCreatingBackup || books.isEmpty)
        }
        .appCardStyle()
    }

    // MARK: - Restore Section Card
    private var restoreSectionCard: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            HStack {
                Label("Yedekten Geri Yükle", systemImage: "arrow.triangle.2.circlepath.doc.on.clipboard")
                    .font(.headline)
                    .foregroundStyle(.purple)
                Spacer()
            }

            Text("Daha önce aldığınız bir Kitaplarım (.kitaplarim veya .json) yedek dosyasını seçerek kütüphanenizi geri yükleyin.")
                .font(.caption)
                .foregroundStyle(.secondary)

            Button {
                showingFileImporter = true
            } label: {
                HStack {
                    Image(systemName: "folder.badge.plus")
                    Text("Yedek Dosyası Seç")
                }
                .font(.subheadline.bold())
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
            }
            .buttonStyle(.bordered)
            .tint(.purple)
        }
        .appCardStyle()
    }

    // MARK: - Existing Backups Card with Deletion
    private var existingBackupsCard: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            HStack {
                Text("Cihazdaki Son Yedekler")
                    .font(.headline)
                Spacer()
                Text("\(availableBackups.count) Yedek")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.bottom, 2)

            ForEach(availableBackups, id: \.self) { url in
                HStack {
                    Image(systemName: "doc.zipper")
                        .foregroundStyle(.indigo)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(url.lastPathComponent)
                            .font(.caption.bold())
                            .lineLimit(1)
                        if let date = (try? url.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate {
                            Text(date.appFormattedMedium)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer()

                    // Restore Button
                    Button {
                        restoreFromURL(url)
                    } label: {
                        Text("Yükle")
                            .font(.caption.bold())
                            .foregroundStyle(.indigo)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Color.indigo.opacity(0.12))
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)

                    // Delete Button
                    Button {
                        backupToDelete = url
                    } label: {
                        Image(systemName: "trash")
                            .font(.caption)
                            .foregroundStyle(.red)
                            .padding(6)
                            .background(Color.red.opacity(0.10))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.vertical, 4)
                Divider()
            }
        }
        .appCardStyle()
    }

    // MARK: - Information Banner
    private var infoBannerCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "info.circle.fill")
                    .foregroundStyle(.indigo)
                    .font(.title3)
                VStack(alignment: .leading, spacing: 4) {
                    Text("iCloud & Senkronizasyon Hakkında")
                        .font(.caption.bold())
                        .foregroundStyle(.primary)
                    Text("1. **Otomatik Senkronizasyon**: SwiftData ve CloudKit altyapısı sayesinde eklediğiniz kitaplar aynı Apple ID'ye bağlı tüm cihazlarınızda arka planda otomatik eşitlenir.\n2. **Taşınabilir Yedek (.kitaplarim)**: Kütüphanenizin bağımsız bir arşivini oluşturur. Yedek oluşturulduğunda 'Dosyalara Kaydet' seçeneğiyle iCloud Drive veya cihazınıza doğrudan kaydedebilirsiniz.\n3. **Cihaz Ayarlarında Görünme**: Geliştirme (Development/Test) modundaki uygulamalar production CloudKit container'a bağlanana kadar iOS Ayarlar > iCloud listesinde yer almayabilir; ancak uygulama içi iCloud ve yerel yedekleme tam kapasite çalışır.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineSpacing(3)
                }
            }
        }
        .padding(AppSpacing.md)
        .background(RoundedRectangle(cornerRadius: 14).fill(Color.indigo.opacity(0.07)))
    }

    // MARK: - Logic & Handlers
    private func refreshState() {
        isCheckingStatus = true
        let status = CloudBackupService.shared.checkAccountStatus()
        self.accountStatus = status
        self.isCheckingStatus = false
        self.availableBackups = CloudBackupService.shared.listLocalBackups()
    }

    private func triggerCreateBackup() {
        isCreatingBackup = true
        Task {
            do {
                let backupURL = try await CloudBackupService.shared.createBackup(container: modelContext.container)
                await MainActor.run {
                    self.isCreatingBackup = false
                    self.backupShareURL = backupURL
                    self.availableBackups = CloudBackupService.shared.listLocalBackups()
                    self.toast = ToastMessage(message: "Kütüphane yedeği başarıyla oluşturuldu!", type: .success)
                    self.showShareSheet = true
                }
            } catch {
                await MainActor.run {
                    self.isCreatingBackup = false
                    self.toast = ToastMessage(message: "Yedek oluşturulamadı: \(error.localizedDescription)", type: .error)
                }
            }
        }
    }

    private func deleteBackup(_ url: URL) {
        do {
            try CloudBackupService.shared.deleteBackup(at: url)
            self.availableBackups = CloudBackupService.shared.listLocalBackups()
            self.toast = ToastMessage(message: "Yedek dosyası silindi", type: .warning)
            HapticManager.notification(.warning)
        } catch {
            self.toast = ToastMessage(message: "Silinemedi: \(error.localizedDescription)", type: .error)
        }
    }

    private func handleFileImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            restoreFromURL(url)
        case .failure(let error):
            toast = ToastMessage(message: "Dosya seçilemedi: \(error.localizedDescription)", type: .error)
        }
    }

    private func restoreFromURL(_ url: URL) {
        isRestoring = true
        Task {
            do {
                let result = try await CloudBackupService.shared.restoreBackup(from: url, container: modelContext.container)
                await MainActor.run {
                    self.isRestoring = false
                    self.restoreResultAlertText = "\(result.booksAdded) yeni kitap ve \(result.listsAdded) liste kütüphanenize başarıyla eklendi."
                }
            } catch {
                await MainActor.run {
                    self.isRestoring = false
                    self.toast = ToastMessage(message: "Geri yükleme başarısız: \(error.localizedDescription)", type: .error)
                }
            }
        }
    }

    // MARK: - Computed Helpers
    private var statusIcon: String {
        switch accountStatus {
        case .available: return "checkmark.icloud.fill"
        case .noAccount: return "xmark.icloud.fill"
        case .restricted: return "lock.icloud.fill"
        case .couldNotDetermine: return "exclamationmark.icloud.fill"
        }
    }

    private var statusColor: Color {
        switch accountStatus {
        case .available: return .green
        case .noAccount, .restricted: return .red
        case .couldNotDetermine: return .orange
        }
    }

    private var statusDescription: String {
        switch accountStatus {
        case .available: return "iCloud Hesabı Aktif ve Bağlı"
        case .noAccount: return "iCloud Girişi Bulunamadı (Cihaz Ayarlarını Kontrol Edin)"
        case .restricted: return "iCloud Erişimi Kısıtlı"
        case .couldNotDetermine: return "iCloud Durumu Kontrol Edilemiyor"
        }
    }
}

// MARK: - Share Sheet Helper (UIActivityViewController)
struct ShareActivityView: UIViewControllerRepresentable {
    let activityItems: [Any]
    let applicationActivities: [UIActivity]? = nil

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: applicationActivities)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
