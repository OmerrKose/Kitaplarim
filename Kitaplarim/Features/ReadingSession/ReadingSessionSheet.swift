//
//  ReadingSessionSheet.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.08.2026.
//

import SwiftUI
import SwiftData
import Combine

struct ReadingSessionSheet: View {
    @Bindable var book: Book
    var onComplete: (() -> Void)? = nil
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase

    @State private var engine = ReadingSessionEngine()
    @State private var startPage: Int = 0
    @State private var endPage: Int = 0
    @State private var showSummary = false
    @State private var showExitConfirmationDialog = false
    @State private var hasSavedOrDiscarded = false
    @State private var initialStatus: ReadingStatus = .reading

    private let timer = Timer.publish(every: 1.0, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {

                    // ─── Book Header ───────────────────────────────────────────
                    HStack(spacing: 16) {
                        BookCoverView(
                            book: book,
                            width: 54,
                            height: 80,
                            cornerRadius: 8,
                            shadowRadius: 8
                        )

                        VStack(alignment: .leading, spacing: 4) {
                            Text(book.title)
                                .font(.headline)
                                .lineLimit(2)

                            if !book.authors.isEmpty {
                                Text(book.authors.joined(separator: ", "))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            if let total = book.pageCount {
                                Text("Hedef: \(total) sayfa • Başlangıç: \(startPage). sayfa")
                                    .font(.caption2.bold())
                                    .foregroundStyle(AppColors.accent)
                            }
                        }
                        Spacer()
                    }
                    .padding(14)
                    .background(AppColors.surface)
                    .clipShape(RoundedRectangle(cornerRadius: AppRadius.card))
                    .appSubtleBorder(radius: AppRadius.card)

                    // ─── Timer Display & Ring ──────────────────────────────────
                    VStack(spacing: 16) {
                        ZStack {
                            Circle()
                                .stroke(AppColors.accent.opacity(0.12), lineWidth: 12)
                                .frame(width: 210, height: 210)

                            Circle()
                                .trim(from: 0, to: min(1.0, CGFloat(engine.elapsedTime.truncatingRemainder(dividingBy: 3600)) / 3600.0))
                                .stroke(
                                    LinearGradient(colors: [AppColors.accent, AppColors.accent.opacity(0.7)], startPoint: .topLeading, endPoint: .bottomTrailing),
                                    style: StrokeStyle(lineWidth: 12, lineCap: .round)
                                )
                                .rotationEffect(.degrees(-90))
                                .frame(width: 210, height: 210)
                                .animation(.linear(duration: 1.0), value: engine.elapsedTime)

                            VStack(spacing: 6) {
                                Text(engine.formatTimer(engine.elapsedTime))
                                    .font(.system(size: 42, weight: .bold, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(.primary)

                                HStack(spacing: 6) {
                                    Circle()
                                        .fill(engine.timerActive ? Color.green : Color.orange)
                                        .frame(width: 8, height: 8)
                                    Text(engine.timerActive ? "Okunuyor..." : "Duraklatıldı")
                                        .font(.caption.bold())
                                        .foregroundStyle(engine.timerActive ? .primary : .secondary)
                                }
                            }
                        }
                        .padding(.vertical, 8)

                        // Ergonomic Primary Controls (54pt height)
                        HStack(spacing: 14) {
                            Button {
                                engine.toggleTimer(endPage: endPage)
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: engine.timerActive ? "pause.fill" : "play.fill")
                                        .font(.headline)
                                    Text(engine.timerActive ? "Duraklat" : "Devam Et")
                                        .font(.headline)
                                }
                                .frame(maxWidth: .infinity)
                                .frame(height: 54)
                                .background(AppColors.accent.opacity(0.14))
                                .foregroundStyle(AppColors.accent)
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                            }
                            .buttonStyle(.plain)

                            Button {
                                handleFinishSession()
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "flag.checkered")
                                        .font(.headline)
                                    Text("Seansı Bitir")
                                        .font(.headline)
                                }
                                .frame(maxWidth: .infinity)
                                .frame(height: 52)
                                .background(AppColors.primaryFill)
                                .foregroundStyle(AppColors.onPrimaryFill)
                                .clipShape(RoundedRectangle(cornerRadius: AppRadius.button))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    pageTrackingSection

                    Spacer(minLength: 30)

                }
                .padding()
            }
            .background(AppColors.background)
            .navigationTitle("Okuma Seansı")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(action: handleCloseAttempt) {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(AppColors.textSecondary)
                            .frame(width: 32, height: 32)
                    }
                    .accessibilityLabel("Kapat")
                }
            }
            .onReceive(timer) { _ in
                engine.reconcileExternalLiveActivityState(for: book, endPage: &endPage) {
                    handleFinishSession()
                }
                if engine.timerActive {
                    engine.recalculateElapsedTime()
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: WidgetDataSyncService.localNotificationName)) { _ in
                engine.reconcileExternalLiveActivityState(for: book, endPage: &endPage) {
                    handleFinishSession()
                }
                if let updatedBookPage = book.currentPage, updatedBookPage > endPage {
                    endPage = updatedBookPage
                }
            }
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .active {
                    engine.reconcileExternalLiveActivityState(for: book, endPage: &endPage) {
                        handleFinishSession()
                    }
                    if engine.timerActive {
                        engine.recalculateElapsedTime()
                    }
                }
            }
            .onChange(of: endPage) { _, newPage in
                engine.updatePage(newPage: newPage, for: book)
            }
            .onAppear {
                startPage = book.currentPage ?? 0
                endPage = startPage
                initialStatus = book.status
                engine.startSession(for: book, startPage: startPage, modelContext: modelContext)
            }
            .onDisappear {
                if !hasSavedOrDiscarded && !showSummary {
                    engine.discardSession(book: book, initialPage: startPage, initialStatus: initialStatus, modelContext: modelContext)
                }
                engine.endActivityOnDisappear()
            }
            .interactiveDismissDisabled(hasProgress)
            .background(
                SheetDismissAttemptRepresentable(isEnabled: hasProgress) {
                    showExitConfirmationDialog = true
                }
            )
            .confirmationDialog(
                "Seansı sonlandır?",
                isPresented: $showExitConfirmationDialog,
                titleVisibility: .visible
            ) {
                Button("Kaydet ve Kapat") {
                    saveAndClose()
                }
                Button("Kaydetmeden Çık", role: .destructive) {
                    discardAndClose()
                }
                Button("Okumaya Devam Et", role: .cancel) {}
            }
            .tint(AppColors.accent)
            .sheet(isPresented: $showSummary) {
                ReadingSessionSummaryView(
                    book: book,
                    startPage: startPage,
                    endPage: endPage,
                    elapsedTime: engine.elapsedTime,
                    onDismiss: {
                        showSummary = false
                        dismiss()
                    }
                )
                .appColorScheme()
            }
            .logViewAppearance("ReadingSessionSheet")
        }
    }

    // MARK: - Page Tracking Section
    @ViewBuilder
    private var pageTrackingSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("Okunan Sayfa Takibi", systemImage: "book.pages")
                    .font(.headline)
                Spacer()
                if endPage > startPage {
                    Text("+\(endPage - startPage) Sayfa")
                        .font(.caption.bold())
                        .foregroundStyle(.green)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.green.opacity(0.12))
                        .clipShape(Capsule())
                }
            }

            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Başlangıç")
                        .font(.caption2.bold())
                        .foregroundStyle(.secondary)
                    Text("\(startPage)")
                        .font(.title2.bold())
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 14))

                VStack(alignment: .leading, spacing: 4) {
                    Text("Şu Anki / Bitiş Sayfası")
                        .font(.caption2.bold())
                        .foregroundStyle(.secondary)
                    HStack {
                        TextField("Sayfa", value: $endPage, format: .number)
                            .font(.title2.bold())
                            .keyboardType(.numberPad)
                            .foregroundStyle(AppColors.accent)

                        Stepper("", value: $endPage, in: startPage...(book.pageCount ?? 9999))
                            .labelsHidden()
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 14))
            }

            // Quick Add Page Chips (+1, +5, +10)
            HStack(spacing: 10) {
                Text("Hızlı Ekle:")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)

                ForEach([1, 5, 10, 20], id: \.self) { increment in
                    Button {
                        let maxPages = book.pageCount ?? 9999
                        let newPage = min(maxPages, endPage + increment)
                        withAnimation(.spring(response: 0.25)) {
                            endPage = newPage
                        }
                        HapticManager.impact(.light)
                    } label: {
                        Text("+\(increment)")
                            .font(.subheadline.bold())
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Color(.tertiarySystemGroupedBackground))
                            .foregroundStyle(.primary)
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(AppColors.accent.opacity(0.3), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
            }

            // Live Stats calculation
            if endPage > startPage && engine.elapsedTime >= 15 {
                let pagesRead = endPage - startPage
                let minutes = engine.elapsedTime / 60.0
                let pace = minutes / Double(pagesRead)
                HStack {
                    Image(systemName: "bolt.fill")
                        .foregroundStyle(.indigo)
                    Text("\(pagesRead) sayfa okundu • Ortalama Hız: \(String(format: "%.1f", pace)) dk / sayfa")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)
                    Spacer()
                }
                .padding(.horizontal, 4)
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    /// Read-only (evaluated during rendering): the 1 s timer keeps `elapsedTime` current.
    private var hasProgress: Bool {
        engine.elapsedTime >= 10 || endPage != startPage
    }

    private func handleCloseAttempt() {
        if engine.timerActive {
            engine.recalculateElapsedTime()
        }
        if hasProgress {
            showExitConfirmationDialog = true
        } else {
            discardAndClose()
        }
    }

    private func saveAndClose() {
        hasSavedOrDiscarded = true
        let result = engine.finishSession(book: book, startPage: startPage, endPage: endPage, modelContext: modelContext)
        dismiss()
        if result == .completed {
            onComplete?()
        }
    }

    private func discardAndClose() {
        hasSavedOrDiscarded = true
        engine.discardSession(book: book, initialPage: startPage, initialStatus: initialStatus, modelContext: modelContext)
        dismiss()
    }

    private func handleFinishSession() {
        hasSavedOrDiscarded = true
        let result = engine.finishSession(book: book, startPage: startPage, endPage: endPage, modelContext: modelContext)
        switch result {
        case .dismissedAccidental:
            dismiss()
        case .completed:
            dismiss()
            onComplete?()
        case .showSummary:
            showSummary = true
        }
    }

    // MARK: - Interactive Dismiss Attempt Representable
    private struct SheetDismissAttemptRepresentable: UIViewControllerRepresentable {
        var isEnabled: Bool
        var onAttempt: () -> Void

        func makeCoordinator() -> Coordinator {
            Coordinator(onAttempt: onAttempt)
        }

        func makeUIViewController(context: Context) -> UIViewController {
            let vc = UIViewController()
            vc.view.backgroundColor = .clear
            return vc
        }

        func updateUIViewController(_ uiViewController: UIViewController, context: Context) {
            context.coordinator.onAttempt = onAttempt
            guard isEnabled else { return }
            DispatchQueue.main.async {
                if let presentationController = uiViewController.parent?.presentationController ?? uiViewController.presentationController {
                    presentationController.delegate = context.coordinator
                }
            }
        }

        final class Coordinator: NSObject, UIAdaptivePresentationControllerDelegate {
            var onAttempt: () -> Void

            init(onAttempt: @escaping () -> Void) {
                self.onAttempt = onAttempt
            }

            func presentationControllerDidAttemptToDismiss(_ presentationController: UIPresentationController) {
                onAttempt()
            }
        }
    }
}
