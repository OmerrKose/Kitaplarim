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
            applySessionModifiers(to: sessionContent)
        }
    }

    // MARK: - Subviews

    private var sessionContent: some View {
        ScrollView {
            VStack(spacing: 20) {
                bookHeader

                ReadingSessionTimerView(
                    elapsedTime: engine.elapsedTime,
                    timerActive: engine.timerActive,
                    formattedTimer: ReadingSessionActivityAttributes.clockString(engine.elapsedTime),
                    onToggleTimer: {
                        engine.toggleTimer(endPage: endPage)
                    },
                    onFinishSession: {
                        handleFinishSession()
                    }
                )

                ReadingSessionPageTrackingSection(
                    startPage: startPage,
                    endPage: $endPage,
                    maxPages: book.pageCount ?? 9999,
                    elapsedTime: engine.elapsedTime
                )

                Spacer(minLength: 30)
            }
            .padding()
        }
    }

    private var bookHeader: some View {
        HStack(spacing: 16) {
            BookCoverView(
                book: book,
                width: 54,
                height: 80,
                cornerRadius: AppRadius.cover,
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
    }

    // MARK: - Modifiers Wrapper

    @ViewBuilder
    private func applySessionModifiers(to content: some View) -> some View {
        content
            .background(AppColors.background)
            .navigationTitle("Okuma Seansı")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbarContent }
            .onReceive(timer) { _ in handleTimerTick() }
            .onReceive(NotificationCenter.default.publisher(for: WidgetDataSyncService.localNotificationName)) { _ in
                handleWidgetNotification()
            }
            .onChange(of: scenePhase) { _, newPhase in handleScenePhase(newPhase) }
            .onChange(of: endPage) { _, newPage in
                engine.updatePage(newPage: newPage, for: book)
            }
            .onAppear(perform: handleAppear)
            .onDisappear(perform: handleDisappear)
            .interactiveDismissDisabled(hasProgress)
            .background(dismissRepresentable)
            .confirmationDialog(
                "Seansı sonlandır?",
                isPresented: $showExitConfirmationDialog,
                titleVisibility: .visible
            ) {
                exitConfirmationButtons
            }
            .tint(AppColors.accent)
            .sheet(isPresented: $showSummary) {
                summarySheet
                    .appColorScheme()
            }
            .logViewAppearance("ReadingSessionSheet")
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button(action: handleCloseAttempt) {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(AppColors.textSecondary)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Kapat")
        }
    }

    @ViewBuilder
    private var exitConfirmationButtons: some View {
        Button("Kaydet ve Kapat") {
            saveAndClose()
        }
        Button("Kaydetmeden Çık", role: .destructive) {
            discardAndClose()
        }
        Button("Okumaya Devam Et", role: .cancel) {}
    }

    @ViewBuilder
    private var summarySheet: some View {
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
    }

    private var dismissRepresentable: some View {
        SheetDismissAttemptRepresentable(isEnabled: hasProgress) {
            handleCloseAttempt()
        }
    }

    // MARK: - Event Handlers

    private func handleTimerTick() {
        engine.reconcileExternalLiveActivityState(for: book, endPage: &endPage) {
            handleFinishSession()
        }
        if engine.timerActive {
            engine.recalculateElapsedTime()
        }
    }

    private func handleWidgetNotification() {
        engine.reconcileExternalLiveActivityState(for: book, endPage: &endPage) {
            handleFinishSession()
        }
        if let updatedBookPage = book.currentPage, updatedBookPage > endPage {
            endPage = updatedBookPage
        }
    }

    private func handleScenePhase(_ newPhase: ScenePhase) {
        if newPhase == .active {
            engine.reconcileExternalLiveActivityState(for: book, endPage: &endPage) {
                handleFinishSession()
            }
            if engine.timerActive {
                engine.recalculateElapsedTime()
            }
        }
    }

    private func handleAppear() {
        startPage = book.currentPage ?? 0
        endPage = startPage
        initialStatus = book.status
        engine.startSession(for: book, startPage: startPage, modelContext: modelContext)
    }

    private func handleDisappear() {
        if !hasSavedOrDiscarded && !showSummary {
            engine.discardSession(book: book, initialPage: startPage, initialStatus: initialStatus, modelContext: modelContext)
        }
        engine.endActivityOnDisappear()
    }
    // MARK: - State & Navigation Logic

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
}
