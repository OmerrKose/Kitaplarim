//
//  CloudSyncSettingsView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.08.2026.
//

import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct CloudSyncSettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var books: [Book]
    @Query private var lists: [LibraryList]

    @State private var viewModel = CloudSyncSettingsViewModel()
    @AppStorage("autoCloudBackupEnabled") private var autoCloudBackupEnabled = true

    var body: some View {
        ScrollView {
            VStack(spacing: AppSpacing.lg) {

                // ─── Cloud Status Header Card ──────────────────────────────
                CloudSyncStatusHeaderCard(
                    bookCount: books.count,
                    listCount: lists.count,
                    lastBackupDateString: viewModel.lastBackupDateString
                )

                // ─── Backup Section Card ───────────────────────────────────
                backupSectionCard

                // ─── Restore Section Card ──────────────────────────────────
                restoreSectionCard

                // ─── Available Backups List Card with Deletion ─────────────
                if !viewModel.availableBackups.isEmpty {
                    CloudBackupHistorySection(
                        availableBackups: viewModel.availableBackups,
                        onRestore: { url in
                            viewModel.pendingRestoreURL = url
                        },
                        onDelete: { url in
                            viewModel.backupToDelete = url
                        },
                        onDeleteAll: {
                            viewModel.showDeleteAllAlert = true
                        }
                    )
                }

                // ─── Information Banner (Auto vs Manual + Test explanation) ─
                infoBannerCard

            }
            .padding(AppSpacing.md)
        }
        .paperBackground()
        .navigationTitle("Yedekleme")
        .navigationBarTitleDisplayMode(.inline)
        .toast($viewModel.toast)
        .onAppear {
            viewModel.refreshState()
        }
        .fileImporter(
            isPresented: $viewModel.showingFileImporter,
            allowedContentTypes: [UTType.json, UTType(filenameExtension: "kitaplarim") ?? .data],
            allowsMultipleSelection: false
        ) { result in
            viewModel.handleFileImport(result, container: modelContext.container)
        }
        .sheet(isPresented: $viewModel.showShareSheet) {
            if let url = viewModel.backupShareURL {
                ShareActivityView(activityItems: [url])
            }
        }
        .messageAlert("Yedek Geri Yüklendi", message: $viewModel.restoreResultAlertText)
        .alert(
            "Yedekten Geri Yüklensin mi?",
            isPresented: Binding(
                get: { viewModel.pendingRestoreURL != nil },
                set: { if !$0 { viewModel.pendingRestoreURL = nil } }
            ),
            presenting: viewModel.pendingRestoreURL
        ) { url in
            Button("İptal", role: .cancel) { viewModel.pendingRestoreURL = nil }
            Button("Geri Yükle") {
                viewModel.pendingRestoreURL = nil
                viewModel.restoreFromURL(url, container: modelContext.container)
            }
        } message: { url in
            Text("\"\(url.lastPathComponent)\" yedeğindeki kitap ve listeler kütüphanenize eklenecek.")
        }
        .blockingLoading(viewModel.isRestoring)
        .destructiveConfirmation(
            item: $viewModel.backupToDelete,
            title: "Yedeği Sil",
            message: { (url: URL) in "\"\(url.lastPathComponent)\" dosyasını silmek istediğinize emin misiniz?" },
            confirmTitle: "Sil"
        ) { url in
            viewModel.deleteBackup(url)
        }
        .destructiveConfirmation(
            isPresented: $viewModel.showDeleteAllAlert,
            title: "Tüm Yedekleri Sil",
            message: "Cihazdaki tüm yedek dosyaları kalıcı olarak silinecektir. Emin misiniz?",
            confirmTitle: "Tümünü Sil"
        ) {
            viewModel.deleteAllBackups()
        }
        .logViewAppearance("CloudSyncSettingsView")
    }

    // MARK: - Backup Section Card
    private var backupSectionCard: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            HStack {
                Label("Kütüphane Yedeği Al", systemImage: "arrow.down.doc.fill")
                    .font(.headline)
                    .foregroundStyle(AppColors.primary)
                Spacer()
            }

            Text("Kitaplığınızı bu cihaza yedekleyin; cihaz değiştirince kolayca geri yükleyebilirsiniz.")
                .font(.caption)
                .foregroundStyle(.secondary)

            Toggle("Günlük otomatik yedek", isOn: $autoCloudBackupEnabled)
                .font(.subheadline.bold())
                .tint(AppColors.primary)

            Button {
                viewModel.triggerCreateBackup(container: modelContext.container)
            } label: {
                HStack {
                    if viewModel.isCreatingBackup {
                        ProgressView().tint(.white)
                        Text("Yedek Oluşturuluyor...")
                    } else {
                        Image(systemName: "arrow.down.doc")
                        Text("Şimdi Yedek Oluştur")
                    }
                }
                .font(.subheadline.bold())
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
            .tint(AppColors.primary)
            .disabled(viewModel.isCreatingBackup || books.isEmpty)

            if books.isEmpty {
                Text("Yedek oluşturmak için önce kütüphanene en az bir kitap ekle.")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textSecondary)
            }
        }
        .appCardStyle()
    }

    // MARK: - Restore Section Card
    private var restoreSectionCard: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            HStack {
                Label("Yedekten Geri Yükle", systemImage: "arrow.triangle.2.circlepath.doc.on.clipboard")
                    .font(.headline)
                    .foregroundStyle(AppColors.primary)
                Spacer()
            }

            Text("Daha önce kaydettiğiniz bir yedek dosyasını seçerek kitaplığınızı geri yükleyin.")
                .font(.caption)
                .foregroundStyle(.secondary)

            Button {
                viewModel.showingFileImporter = true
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
            .tint(AppColors.primary)
        }
        .appCardStyle()
    }

    // MARK: - Information Banner
    private var infoBannerCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "info.circle.fill")
                    .foregroundStyle(AppColors.primary)
                    .font(.title3)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Yedekleme ve Senkronizasyon")
                        .font(.caption.bold())
                        .foregroundStyle(.primary)
                    Text("Kitaplığın Kitaplarım sunucusuyla eşitlenir. Yedekler bu cihaza kaydedilir; Dosyalar > iPhone'umda > Kitaplarım klasöründen ulaşabilir veya paylaşabilirsin.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineSpacing(3)
                }
            }
        }
        .padding(AppSpacing.md)
        .background(RoundedRectangle(cornerRadius: AppRadius.md, style: .continuous).fill(AppColors.primary.opacity(0.07)))
    }
}
