//
//  DiagnosticsListView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 02.11.2026.
//

import SwiftUI

struct DiagnosticsListView: View {
    @State private var reports: [DiagnosticReport] = []
    @State private var showClearConfirmation = false

    private let dateFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateStyle = .short
        df.timeStyle = .short
        df.locale = Locale(identifier: "tr_TR")
        return df
    }()

    var body: some View {
        List {
            if reports.isEmpty {
                emptyStateView
            } else {
                Section {
                    ForEach(reports) { report in
                        NavigationLink(destination: DiagnosticDetailView(report: report)) {
                            reportRow(for: report)
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                delete(report: report)
                            } label: {
                                Label("Sil", systemImage: "trash")
                            }
                        }
                    }
                } header: {
                    Text("Kayıtlı Raporlar (\(reports.count)/20)")
                } footer: {
                    Text("MetricKit çökme, takılma ve kaynak aşımı raporları cihazınızda en fazla 20 adet olarak saklanır.")
                }
            }
        }
        .navigationTitle("Tanılama Raporları")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if !reports.isEmpty {
                    Button(role: .destructive) {
                        showClearConfirmation = true
                    } label: {
                        Text("Temizle")
                            .font(.subheadline)
                    }
                }
            }
        }
        .confirmationDialog(
            "Tüm Tanılama Raporlarını Sil?",
            isPresented: $showClearConfirmation,
            titleVisibility: .visible
        ) {
            Button("Tümünü Sil", role: .destructive) {
                clearAll()
            }
            Button("Vazgeç", role: .cancel) {}
        } message: {
            Text("Kayıtlı tüm tanı ve çökme raporları kalıcı olarak silinecek.")
        }
        .onAppear {
            loadReports()
        }
        .refreshable {
            loadReports()
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: AppSpacing.md) {
            Image(systemName: "checkmark.shield")
                .font(.system(size: 44))
                .foregroundStyle(.secondary)

            Text("Tanılama Raporu Yok")
                .font(.headline)
                .foregroundStyle(AppColors.primaryText)

            Text("MetricKit tarafından henüz kaydedilmiş bir çökme, takılma veya kaynak aşımı raporu bulunmuyor.")
                .font(.subheadline)
                .foregroundStyle(AppColors.secondaryText)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)

            #if DEBUG
            Button {
                generateTestReport()
            } label: {
                Label("Test Raporu Oluştur (Debug)", systemImage: "plus.circle")
                    .font(.caption.weight(.medium))
            }
            .buttonStyle(.bordered)
            .padding(.top, 8)
            #endif
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
        .listRowBackground(Color.clear)
    }

    private func reportRow(for report: DiagnosticReport) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: AppRadius.small, style: .continuous)
                    .fill(badgeColor(for: report.type).opacity(0.12))
                    .frame(width: 36, height: 36)
                Image(systemName: badgeIcon(for: report.type))
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(badgeColor(for: report.type))
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(report.type)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppColors.primaryText)
                    Spacer()
                    Text(dateFormatter.string(from: report.timestamp))
                        .font(.caption2)
                        .foregroundStyle(AppColors.secondaryText)
                }

                Text(report.summary)
                    .font(.caption)
                    .foregroundStyle(AppColors.secondaryText)
                    .lineLimit(2)
            }

            if let fileURL = DiagnosticsService.shared.fileURL(for: report.id) {
                ShareLink(item: fileURL) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(AppColors.primary)
                        .frame(width: 30, height: 30)
                }
                .buttonStyle(.plain)
            } else {
                ShareLink(item: report.shareableText) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(AppColors.primary)
                        .frame(width: 30, height: 30)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 4)
    }

    private func badgeIcon(for type: String) -> String {
        if type.contains("Crash") || type.contains("Çökme") {
            return "exclamationmark.triangle.fill"
        } else if type.contains("Hang") || type.contains("Takılma") {
            return "clock.badge.exclamationmark"
        } else if type.contains("CPU") {
            return "cpu"
        } else if type.contains("Disk") {
            return "internaldrive"
        }
        return "waveform.path.ecg"
    }

    private func badgeColor(for type: String) -> Color {
        if type.contains("Crash") || type.contains("Çökme") {
            return AppColors.destructive
        } else if type.contains("Hang") || type.contains("Takılma") {
            return AppColors.warning
        } else if type.contains("CPU") {
            return .purple
        } else if type.contains("Disk") {
            return .blue
        }
        return AppColors.primary
    }

    private func loadReports() {
        reports = DiagnosticsService.shared.loadReports()
    }

    private func delete(report: DiagnosticReport) {
        DiagnosticsService.shared.deleteReport(id: report.id)
        loadReports()
    }

    private func clearAll() {
        DiagnosticsService.shared.clearAllReports()
        loadReports()
    }

    #if DEBUG
    private func generateTestReport() {
        DiagnosticsService.shared.recordReport(
            type: "Takılma (Hang)",
            summary: "Ana iş parçacığı 1.45 sn yanıt vermedi (Test)",
            details: [
                "hangDurationSeconds": "1.450",
                "testNote": "Geliştirici modu test tanılaması"
            ]
        )
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            loadReports()
        }
    }
    #endif
}

// MARK: - Diagnostic Detail View

struct DiagnosticDetailView: View {
    let report: DiagnosticReport

    private let dateFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateStyle = .medium
        df.timeStyle = .medium
        df.locale = Locale(identifier: "tr_TR")
        return df
    }()

    var body: some View {
        List {
            Section("Genel Bilgiler") {
                detailRow("Tür", report.type)
                detailRow("Tarih", dateFormatter.string(from: report.timestamp))
                detailRow("Uygulama Sürümü", report.appVersion)
                detailRow("İşletim Sistemi", report.osVersion)
                detailRow("Rapor ID", report.id)
            }

            Section("Özet") {
                Text(report.summary)
                    .font(.subheadline)
                    .foregroundStyle(AppColors.primaryText)
            }

            if !report.details.isEmpty {
                Section("Detaylar") {
                    ForEach(report.details.sorted(by: { $0.key < $1.key }), id: \.key) { key, value in
                        detailRow(key, value)
                    }
                }
            }
        }
        .navigationTitle(report.type)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if let fileURL = DiagnosticsService.shared.fileURL(for: report.id) {
                    ShareLink(item: fileURL) {
                        Image(systemName: "square.and.arrow.up")
                    }
                } else {
                    ShareLink(item: report.shareableText) {
                        Image(systemName: "square.and.arrow.up")
                    }
                }
            }
        }
    }

    private func detailRow(_ title: String, _ value: String) -> some View {
        HStack(alignment: .top) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(AppColors.secondaryText)
            Spacer()
            Text(value)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AppColors.primaryText)
                .multilineTextAlignment(.trailing)
        }
    }
}
