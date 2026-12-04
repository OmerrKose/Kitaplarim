//
//  DiagnosticsListView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 02.11.2026.
//

import SwiftUI

struct DiagnosticsListView: View {
    @State private var reports: [StoredDiagnosticReport] = []
    @State private var showClearConfirmation = false

    private var dateFormatter: DateFormatter { AppDateFormatters.shortDateTime }

    var body: some View {
        List {
            Group {
            if reports.isEmpty {
                emptyStateView
            } else {
                Section {
                    ForEach(reports) { stored in
                        NavigationLink(destination: DiagnosticDetailView(stored: stored)) {
                            reportRow(for: stored)
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                delete(stored)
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
            // Warm card rows instead of the cool system gray.
            .listRowBackground(AppColors.card)
        }
        .paperListBackground()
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
        .destructiveConfirmation(
            isPresented: $showClearConfirmation,
            title: "Tüm Tanılama Raporlarını Sil?",
            message: "Kayıtlı tüm tanı ve çökme raporları kalıcı olarak silinecek.",
            confirmTitle: "Tümünü Sil"
        ) {
            clearAll()
        }
        .onAppear {
            loadReports()
        }
        .refreshable {
            loadReports()
        }
    }

    private var emptyStateView: some View {
        KitaplarimEmptyStateView(
            title: "Tanılama Raporu Yok",
            systemImage: "checkmark.shield",
            description: "MetricKit tarafından henüz kaydedilmiş bir çökme, takılma veya kaynak aşımı raporu bulunmuyor. Gerçek bir çökme veya takılma olursa iOS raporu genellikle ertesi gün iletir."
        )
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
        .listRowBackground(Color.clear)
    }

    private func reportRow(for stored: StoredDiagnosticReport) -> some View {
        let report = stored.report
        return HStack(spacing: 12) {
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

            ShareLink(item: stored.fileURL) {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppColors.primary)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Raporu paylaş")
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

    private func delete(_ stored: StoredDiagnosticReport) {
        DiagnosticsService.shared.deleteReport(stored)
        loadReports()
    }

    private func clearAll() {
        DiagnosticsService.shared.clearAllReports()
        loadReports()
    }

}

// MARK: - Diagnostic Detail View

struct DiagnosticDetailView: View {
    let stored: StoredDiagnosticReport

    private var report: DiagnosticReport { stored.report }

    private var dateFormatter: DateFormatter { AppDateFormatters.mediumDateTime }

    var body: some View {
        List {
            Group {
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
            // Warm card rows instead of the cool system gray.
            .listRowBackground(AppColors.card)
        }
        .paperListBackground()
        .navigationTitle(report.type)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                ShareLink(item: stored.fileURL) {
                    Image(systemName: "square.and.arrow.up")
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
