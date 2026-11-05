//
//  BookDetailActiveReadingView.swift
//  Kitaplarim
//

import SwiftUI
import SwiftData
struct BookDetailActiveReadingView: View {
    @Bindable var book: Book
    var onStartSession: (() -> Void)? = nil
    var onComplete: (() -> Void)? = nil

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query private var dailyLogs: [DailyReadingLog]

    private var paceEstimate: ReadingPaceEstimate? {
        ReadingPaceEstimator.estimate(book: book, dailyLogs: dailyLogs)
    }

    private var totalPages: Int? {
        guard let count = book.pageCount, count > 0 else { return nil }
        return count
    }
    private var current: Double { Double(book.currentPage ?? 0) }
    private var total: Double { Double(totalPages ?? 0) }
    private var hasTotal: Bool { total > 0 }
    private var progress: Double { hasTotal ? min(max(current / total, 0.0), 1.0) : 0.0 }

    var body: some View {
        VStack(spacing: AppSpacing.md) {
            // ─── Inline Stepper & Numeric Input Row: [−] 64 / 160 sayfa [+] ─
            BookDetailProgressInputView(book: book, onComplete: onComplete)

            // ─── Thin Progress Bar + %40 ──────────────────────────────────
            if hasTotal {
                HStack(spacing: 10) {
                    GeometryReader { geometry in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(AppColors.secondarySurface)
                                .frame(height: 5)

                            Capsule()
                                .fill(Color.readingProgressColor(for: progress))
                                .frame(
                                    width: max(0, min(geometry.size.width * CGFloat(progress), geometry.size.width)),
                                    height: 5
                                )
                        }
                    }
                    .frame(height: 5)
                    .accessibilityHidden(true)

                    Text("%\(Int(progress * 100))")
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(Color.readingProgressColor(for: progress))
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Okuma ilerlemesi yüzde \(Int(progress * 100))")
            }

            // ─── Pace Line (if computed) ──────────────────────────────────
            if let paceEstimate {
                HStack(spacing: 5) {
                    Image(systemName: "calendar.badge.clock")
                        .font(AppTypography.captionSmall)
                        .foregroundStyle(AppColors.primary)
                    Text(paceEstimate.readingCardText)
                        .font(AppTypography.caption)
                    Spacer()
                }
                .foregroundStyle(AppColors.textSecondary)
                .padding(.top, -2)
                .accessibilityElement(children: .combine)
                .accessibilityLabel(paceEstimate.readingCardText)
            } else if let paceText = book.estimatedRemainingReadingTimeText {
                HStack(spacing: 5) {
                    Image(systemName: "clock")
                        .font(AppTypography.captionSmall)
                    Text("Kalan süre: ~\(paceText)")
                        .font(AppTypography.caption)
                    if let pace = book.averageMinutesPerPage {
                        Text("· ~\(String(format: "%.1f", pace)) dk/sf")
                            .font(AppTypography.captionSmall)
                            .foregroundStyle(AppColors.textTertiary)
                    }
                    Spacer()
                }
                .foregroundStyle(AppColors.textSecondary)
                .padding(.top, -2)
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Tahmini kalan okuma süresi yaklaşık \(paceText)")
            }

            // ─── Actions: Primary Start/Continue & Small Secondary Bitirdim ─
            VStack(spacing: 8) {
                primaryActionButton

                Button {
                    finishBook()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.circle")
                            .font(.system(size: 13, weight: .semibold))
                        Text("Bitirdim")
                            .font(AppTypography.subheadlineBold)
                    }
                    .foregroundStyle(AppColors.textSecondary)
                    .padding(.vertical, 4)
                    .padding(.horizontal, 10)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Kitabı bitir olarak işaretle")
            }
        }
    }

    private var primaryActionButton: some View {
        Button {
            onStartSession?()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: (book.currentPage ?? 0) == 0 ? "play.fill" : "timer")
                    .font(AppTypography.subheadlineBold)
                Text((book.currentPage ?? 0) == 0 ? "Okumaya Başla" : "Okumaya Devam Et")
                    .font(AppTypography.headline)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 46)
            .background(AppColors.primaryFill)
            .foregroundStyle(AppColors.onPrimaryFill)
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel((book.currentPage ?? 0) == 0 ? "Okuma seansı başlat" : "Okuma seansına devam et")
    }

    private func finishBook() {
        let wasNotRead = book.status != .read
        let total = totalPages ?? (book.currentPage ?? 0)
        let animation = reduceMotion ? Animation.easeInOut(duration: 0.15) : AppAnimation.statusChange
        withAnimation(animation) {
            book.status = .read
            book.updatedAt = Date()
            if total > 0 {
                book.currentPage = total
            }
            if book.finishedDate == nil {
                book.finishedDate = Date()
            }
        }
        WidgetDataSyncService.shared.clearPendingPage(for: book.id)
        WidgetDataSyncService.shared.markBookAsActiveRead(bookId: book.id)
        #if canImport(ActivityKit)
        if #available(iOS 16.1, *) {
            ReadingLiveActivityService.shared.endActivity()
        }
        #endif
        HapticManager.notification(.success)
        if wasNotRead {
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(350))
                onComplete?()
            }
        }
    }
}
