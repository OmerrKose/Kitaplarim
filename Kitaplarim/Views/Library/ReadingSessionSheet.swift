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
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase

    @State private var elapsedTime: TimeInterval = 0
    @State private var timerActive = true
    @State private var startPage: Int = 0
    @State private var endPage: Int = 0
    @State private var showSummary = false

    // Wall-clock tracking state
    @State private var sessionStartDate: Date = Date()
    @State private var accumulatedPausedDuration: TimeInterval = 0
    @State private var lastPauseDate: Date? = nil
    @State private var lastObservedLiveActivityUpdate: Date = .distantPast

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
                                .trim(from: 0, to: min(1.0, CGFloat(elapsedTime.truncatingRemainder(dividingBy: 3600)) / 3600.0))
                                .stroke(
                                    LinearGradient(colors: [AppColors.accent, AppColors.accent.opacity(0.7)], startPoint: .topLeading, endPoint: .bottomTrailing),
                                    style: StrokeStyle(lineWidth: 12, lineCap: .round)
                                )
                                .rotationEffect(.degrees(-90))
                                .frame(width: 210, height: 210)
                                .animation(.linear(duration: 1.0), value: elapsedTime)

                            VStack(spacing: 6) {
                                Text(formatTimer(elapsedTime))
                                    .font(.system(size: 42, weight: .bold, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(.primary)

                                HStack(spacing: 6) {
                                    Circle()
                                        .fill(timerActive ? Color.green : Color.orange)
                                        .frame(width: 8, height: 8)
                                    Text(timerActive ? "Okunuyor..." : "Duraklatıldı")
                                        .font(.caption.bold())
                                        .foregroundStyle(timerActive ? .primary : .secondary)
                                }
                            }
                        }
                        .padding(.vertical, 8)

                        // Ergonomic Primary Controls (54pt height)
                        HStack(spacing: 14) {
                            Button {
                                toggleTimer()
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: timerActive ? "pause.fill" : "play.fill")
                                        .font(.headline)
                                    Text(timerActive ? "Duraklat" : "Devam Et")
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
                                finishSession()
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "flag.checkered")
                                        .font(.headline)
                                    Text("Seansı Bitir")
                                        .font(.headline)
                                }
                                .frame(maxWidth: .infinity)
                                .frame(height: 52)
                                .background(AppColors.primary)
                                .foregroundStyle(AppColors.onPrimary)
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
                    Button("Kapat") { dismiss() }
                }
            }
            .onReceive(timer) { _ in
                reconcileExternalLiveActivityState()
                if timerActive {
                    recalculateElapsedTime()
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: WidgetDataSyncService.localNotificationName)) { _ in
                reconcileExternalLiveActivityState()
                if let updatedBookPage = book.currentPage, updatedBookPage > endPage {
                    endPage = updatedBookPage
                }
            }
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .active {
                    reconcileExternalLiveActivityState()
                    if timerActive {
                        recalculateElapsedTime()
                    }
                }
            }
            .onChange(of: endPage) { _, newPage in
                if newPage > (book.currentPage ?? 0) {
                    WidgetDataSyncService.shared.clearPendingPage(for: book.id)
                    book.setProgress(to: newPage)
                }
                if #available(iOS 16.1, *) {
                    ReadingLiveActivityService.shared.updateActivity(
                        isPaused: !timerActive,
                        currentElapsedSeconds: elapsedTime,
                        currentPage: newPage
                    )
                }
            }
            .onAppear {
                startPage = book.currentPage ?? 0
                endPage = startPage
                sessionStartDate = Date()
                accumulatedPausedDuration = 0
                lastPauseDate = nil
                lastObservedLiveActivityUpdate = Date()
                recalculateElapsedTime()

                if book.status != .reading {
                    book.status = .reading
                }
                book.lastReadDate = Date()
                book.updatedAt = Date()
                WidgetDataSyncService.shared.markBookAsActiveRead(bookId: book.id)
                let descriptor = FetchDescriptor<Book>()
                let all = (try? modelContext.fetch(descriptor)) ?? [book]
                WidgetDataSyncService.shared.syncImmediately(books: all)
                if #available(iOS 16.1, *) {
                    ReadingLiveActivityService.shared.startActivity(
                        bookId: book.id,
                        bookTitle: book.title,
                        bookAuthor: book.authors.first ?? "",
                        startPage: startPage,
                        totalPages: book.pageCount ?? 0,
                        sessionStartDate: sessionStartDate
                    )
                }
            }
            .onDisappear {
                if #available(iOS 16.1, *) {
                    if !timerActive {
                        ReadingLiveActivityService.shared.endActivity()
                    }
                }
            }
            .sheet(isPresented: $showSummary) {
                sessionSummaryView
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
            if endPage > startPage && elapsedTime >= 15 {
                let pagesRead = endPage - startPage
                let minutes = elapsedTime / 60.0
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
    // MARK: - Timer Control & Recalculation
    private func reconcileExternalLiveActivityState() {
        guard let state = LiveActivitySyncState.load(),
              state.bookIdString == book.id.uuidString,
              state.updatedAt > lastObservedLiveActivityUpdate else {
            return
        }
        lastObservedLiveActivityUpdate = state.updatedAt

        if state.currentPage > endPage {
            endPage = state.currentPage
        }

        if state.didRequestEnd {
            elapsedTime = max(elapsedTime, state.currentElapsedSeconds)
            LiveActivitySyncState.clear()
            finishSession()
            return
        }

        let shouldBeActive = !state.isPaused
        if shouldBeActive != timerActive {
            timerActive = shouldBeActive
            if shouldBeActive {
                if let pausedAt = lastPauseDate {
                    accumulatedPausedDuration += Date().timeIntervalSince(pausedAt)
                    lastPauseDate = nil
                }
            } else {
                lastPauseDate = state.updatedAt
                elapsedTime = state.currentElapsedSeconds
            }
        }
    }

    private func toggleTimer() {
        withAnimation(.spring(response: 0.3)) {
            timerActive.toggle()
        }
        HapticManager.impact(.medium)

        if timerActive {
            if let pausedAt = lastPauseDate {
                accumulatedPausedDuration += Date().timeIntervalSince(pausedAt)
                lastPauseDate = nil
            }
            recalculateElapsedTime()
            lastObservedLiveActivityUpdate = Date()
            if #available(iOS 16.1, *) {
                ReadingLiveActivityService.shared.updateActivity(
                    isPaused: false,
                    currentElapsedSeconds: elapsedTime,
                    currentPage: endPage
                )
            }
        } else {
            lastPauseDate = Date()
            recalculateElapsedTime()
            lastObservedLiveActivityUpdate = Date()
            if #available(iOS 16.1, *) {
                ReadingLiveActivityService.shared.updateActivity(
                    isPaused: true,
                    currentElapsedSeconds: elapsedTime,
                    currentPage: endPage
                )
            }
        }
    }

    private func recalculateElapsedTime() {
        if timerActive {
            let totalSeconds = Date().timeIntervalSince(sessionStartDate) - accumulatedPausedDuration
            elapsedTime = max(0, totalSeconds)
        }
    }
    // MARK: - Finish Action
    private func finishSession() {
        timerActive = false
        recalculateElapsedTime()
        if #available(iOS 16.1, *) {
            ReadingLiveActivityService.shared.endActivity()
        }

        // If elapsed time is under 10 seconds and no pages were added, assume accidental start and dismiss silently
        if elapsedTime < 10 && endPage == startPage {
            dismiss()
            return
        }

        HapticManager.notification(.success)
        // Persist dedicated ReadingSession record if time was spent or pages were logged
        if elapsedTime >= 10 || endPage > startPage {
            let session = ReadingSession(
                durationSeconds: elapsedTime,
                startPage: startPage,
                endPage: endPage,
                book: book
            )
            modelContext.insert(session)
        }

        if endPage > (book.currentPage ?? 0) {
            book.setProgress(to: endPage)
        } else {
            book.lastReadDate = Date()
        }
        try? modelContext.save()

        WidgetDataSyncService.shared.markBookAsActiveRead(bookId: book.id)
        let finishDescriptor = FetchDescriptor<Book>()
        let allBooksAfterFinish = (try? modelContext.fetch(finishDescriptor)) ?? [book]
        WidgetDataSyncService.shared.syncImmediately(books: allBooksAfterFinish)

        let total = book.pageCount ?? 0
        let isBookCompleted = total > 0 && endPage >= total

        if isBookCompleted {
            dismiss()
        } else {
            showSummary = true
        }
    }

    // MARK: - Dynamic Motivation Feedback Engine
    private var motivationData: (title: String, subtitle: String, icon: String, color: Color) {
        let pages = max(0, endPage - startPage)
        let total = book.pageCount ?? 0

        if total > 0 && endPage >= total {
            return ("Kitabı Bitirdin! 🏆", "Tebrikler! Bu harika eseri tamamladın. Kütüphanene yeni bir başarı ekledin.", "sparkles", .yellow)
        } else if pages == 0 {
            return ("Kısa Bir Mola! ☕", "Okumaya zaman ayırmak bile güzel bir alışkanlıktır. Bir dahaki sefere daha odaklı devam edebilirsin!", "cup.and.saucer.fill", .orange)
        } else if pages <= 10 {
            return ("Güzel Bir Başlangıç! 🌱", "Her sayfa hedefine giden bir adımdır. Yarın hedefini biraz daha artırmayı deneyebilirsin!", "leaf.fill", .green)
        } else if pages <= 30 {
            return ("Verimli Bir Seans! 📚", "Harika bir odaklanma ve tempo yakaladın! Böyle devam et.", "book.closed.fill", .indigo)
        } else {
            return ("Efsanevi İlerleme! 🚀🔥", "Müthiş bir okuma yaptın! Bugünün okuma rekorlarına bir yenisini ekledin.", "flame.fill", .red)
        }
    }

    // MARK: - Summary View
    private var sessionSummaryView: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Spacer()

                let feedback = motivationData

                ZStack {
                    Circle()
                        .fill(feedback.color.opacity(0.14))
                        .frame(width: 88, height: 88)
                    Image(systemName: feedback.icon)
                        .font(.system(size: 40, weight: .bold))
                        .foregroundStyle(feedback.color)
                }

                VStack(spacing: 8) {
                    Text(feedback.title)
                        .font(.title2.bold())
                        .multilineTextAlignment(.center)

                    Text(feedback.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                }

                let pagesRead = max(0, endPage - startPage)
                let mins = Int(elapsedTime / 60)

                VStack(spacing: 14) {
                    HStack {
                        Label("Toplam Süre", systemImage: "clock")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(mins) dk \(Int(elapsedTime) % 60) sn").bold()
                    }
                    Divider()
                    HStack {
                        Label("Okunan Sayfa", systemImage: "book.pages")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(pagesRead) sayfa").bold().foregroundStyle(AppColors.accent)
                    }
                    if pagesRead > 0 && mins > 0 {
                        Divider()
                        HStack {
                            Label("Okuma Hızı", systemImage: "bolt.fill")
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text("\(String(format: "%.1f", Double(mins) / Double(pagesRead))) dk / sayfa").bold().foregroundStyle(.orange)
                        }
                    }
                }
                .padding(18)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 18))
                .padding(.horizontal, 20)

                Spacer()

                Button {
                    showSummary = false
                    dismiss()
                } label: {
                    Text("Tamamla")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .frame(height: 54)
                }
                .buttonStyle(.borderedProminent)
                .tint(AppColors.accent)
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Seans Özeti")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: - Helper
    private func formatTimer(_ time: TimeInterval) -> String {
        let hours = Int(time) / 3600
        let minutes = (Int(time) % 3600) / 60
        let seconds = Int(time) % 60

        if hours > 0 {
            return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%02d:%02d", minutes, seconds)
        }
    }
}
