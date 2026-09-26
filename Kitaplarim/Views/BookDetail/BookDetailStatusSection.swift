//
//  BookDetailStatusSection.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.09.2026.
//

import SwiftUI

struct BookDetailStatusSection: View {
    @Bindable var book: Book
    var onStartSession: (() -> Void)? = nil
    var onComplete: (() -> Void)? = nil
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isEditingPage = false
    @State private var pageInput: String = ""
    private var totalPages: Int? { book.pageCount }
    private var current: Double { Double(book.currentPage ?? 0) }
    private var total: Double { Double(totalPages ?? 0) }
    private var hasTotal: Bool { total > 0 }
    private var progress: Double { hasTotal ? min(max(current / total, 0.0), 1.0) : 0.0 }

    var body: some View {
        VStack(spacing: AppSpacing.md) {
            // ─── Status Header & Selector ─────────────────────────────────
            statusHeaderRow

            // ─── Content based on Status ──────────────────────────────────
            switch book.status {
            case .reading:
                readingProgressContent

            case .wantToRead:
                wantToReadContent

            case .read:
                readCompletedContent

            case .didNotFinish:
                didNotFinishContent
            }
        }
        .padding(AppSpacing.cardPadding)
        .background(AppColors.card)
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.large, style: .continuous))
        .appSubtleBorder(radius: AppRadius.large)
        .appShadow(AppShadow.subtle)
        .onAppear {
            pageInput = String(book.currentPage ?? 0)
        }
        .onChange(of: book.currentPage) { _, newPage in
            pageInput = String(newPage ?? 0)
        }
    }

    // MARK: - Status Header Row (Always Accessible)
    private var statusHeaderRow: some View {
        HStack {
            Menu {
                ForEach(ReadingStatus.allCases) { status in
                    Button {
                        let wasNotRead = book.status != .read
                        withAnimation(AppAnimation.statusChange) {
                            book.status = status
                            if status == .read && book.finishedDate == nil {
                                book.finishedDate = Date()
                            } else if status != .read {
                                book.finishedDate = nil
                            }
                        }
                        HapticManager.selection()
                        if status == .read && wasNotRead {
                            Task { @MainActor in
                                try? await Task.sleep(for: .milliseconds(350))
                                onComplete?()
                            }
                        }
                    } label: {
                        Label(status.localizedKey, systemImage: book.status == status ? "checkmark" : status.icon)
                    }
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: book.status.icon)
                        .font(AppTypography.captionBold)
                        .foregroundStyle(book.status.color)
                        .frame(width: 28, height: 28)
                        .background(book.status.color.opacity(0.12))
                        .clipShape(Circle())

                    VStack(alignment: .leading, spacing: 1) {
                        Text(LocalizedStringKey("Status"))
                            .font(AppTypography.captionSmall)
                            .foregroundStyle(AppColors.textTertiary)
                        HStack(spacing: 4) {
                            Text(book.status.localizedKey)
                                .font(AppTypography.subheadlineBold)
                                .foregroundStyle(AppColors.textPrimary)
                            Image(systemName: "chevron.down")
                                .font(AppTypography.captionSmall)
                                .foregroundStyle(AppColors.textTertiary)
                        }
                    }
                }
            }
            .buttonStyle(.plain)

            Spacer()

            if book.status == .reading && hasTotal {
                Text("%\(Int(progress * 100))")
                    .font(AppTypography.captionBold)
                    .foregroundStyle(Color.readingProgressColor(for: progress))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.readingProgressColor(for: progress).opacity(0.12))
                    .clipShape(Capsule())
            }
        }
    }

    // MARK: - Currently Reading Progress Content
    private var readingProgressContent: some View {
        VStack(spacing: 14) {
            // Progress Bar
            if hasTotal {
                ProgressView(value: progress)
                    .tint(Color.readingProgressColor(for: progress))
                    .scaleEffect(x: 1, y: 1.2, anchor: .center)
            }

            // Current Page Counter & Step Adjusters
            HStack(spacing: 12) {
                // Page Display (tap to edit inline)
                if isEditingPage {
                    HStack(spacing: 6) {
                        TextField("0", text: $pageInput)
                            .keyboardType(.numberPad)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 72)
                            .multilineTextAlignment(.center)
                            .onSubmit { commitPageEdit() }

                        if let tp = totalPages {
                            Text("/ \(tp) sf")
                                .font(AppTypography.subheadline)
                                .foregroundStyle(AppColors.textSecondary)
                        }

                        Button {
                            commitPageEdit()
                        } label: {
                            Image(systemName: "checkmark.circle.fill")
                                .font(AppTypography.body)
                                .foregroundStyle(AppColors.primary)
                        }
                        .buttonStyle(.plain)
                    }
                } else {
                    Button {
                        pageInput = String(book.currentPage ?? 0)
                        isEditingPage = true
                    } label: {
                        HStack(spacing: 4) {
                            Text("\(book.currentPage ?? 0)")
                                .font(AppTypography.title3)
                                .foregroundStyle(AppColors.textPrimary)
                            if let tp = totalPages {
                                Text("/ \(tp) sayfa")
                                    .font(AppTypography.subheadline)
                                    .foregroundStyle(AppColors.textSecondary)
                            }
                            Image(systemName: "pencil")
                                .font(AppTypography.captionSmall)
                                .foregroundStyle(AppColors.textTertiary)
                                .padding(.leading, 2)
                        }
                    }
                    .buttonStyle(.plain)
                }

                Spacer()

                // Subtle, accessible step controls (-1 / +10)
                HStack(spacing: 4) {
                    Button {
                        let animation = reduceMotion ? Animation.easeInOut(duration: 0.15) : AppAnimation.springSnappy
                        withAnimation(animation) {
                            book.incrementProgress(by: -1)
                            pageInput = String(book.currentPage ?? 0)
                        }
                        HapticManager.impact(.light)
                    } label: {
                        Image(systemName: "minus")
                            .font(AppTypography.caption)
                            .frame(width: 28, height: 28)
                            .background(AppColors.secondarySurface)
                            .foregroundStyle(AppColors.textSecondary)
                            .clipShape(Circle())
                    }
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
                    .buttonStyle(.plain)
                    .disabled((book.currentPage ?? 0) <= 0)

                    Button {
                        let animation = reduceMotion ? Animation.easeInOut(duration: 0.15) : AppAnimation.springSnappy
                        let wasNotRead = book.status != .read
                        withAnimation(animation) {
                            book.incrementProgress(by: 10)
                            pageInput = String(book.currentPage ?? 0)
                        }
                        HapticManager.impact(.light)
                        if book.status == .read && wasNotRead {
                            Task { @MainActor in
                                try? await Task.sleep(for: .milliseconds(350))
                                onComplete?()
                            }
                        }
                    } label: {
                        Text("+10")
                            .font(AppTypography.captionSmall)
                            .padding(.horizontal, 8)
                            .frame(height: 28)
                            .background(AppColors.secondarySurface)
                            .foregroundStyle(AppColors.textSecondary)
                            .clipShape(Capsule())
                    }
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
                    .buttonStyle(.plain)
                    .disabled(hasTotal && (book.currentPage ?? 0) >= Int(total))
                }
            }

            // Estimated Remaining Reading Time (clean typographic metadata)
            if let paceText = book.estimatedRemainingReadingTimeText {
                HStack(spacing: 4) {
                    Image(systemName: "clock")
                        .font(AppTypography.captionSmall)
                    Text("\(paceText) kaldı")
                        .font(AppTypography.caption)
                    if let pace = book.averageMinutesPerPage {
                        Text("· ~\(String(format: "%.1f", pace)) dk/sf")
                            .font(AppTypography.captionSmall)
                            .foregroundStyle(AppColors.textTertiary)
                    }
                    Spacer()
                }
                .foregroundStyle(AppColors.textSecondary)
            }

            // Primary CTA: Start / Continue Reading Session & Quick Finish Button
            HStack(spacing: 10) {
                if let onStartSession {
                    let isNotStarted = (book.currentPage ?? 0) == 0 || (book.pageCount ?? 0) == 0
                    Button {
                        onStartSession()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: isNotStarted ? "play.fill" : "timer")
                                .font(AppTypography.subheadlineBold)
                            Text(isNotStarted ? "Okumaya Başla" : "Okumaya Devam Et")
                                .font(AppTypography.headline)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 46)
                        .background(AppColors.primary)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }

                Button {
                    let animation = reduceMotion ? Animation.easeInOut(duration: 0.15) : AppAnimation.statusChange
                    withAnimation(animation) {
                        book.status = .read
                        if let total = book.pageCount, total > 0 {
                            book.currentPage = total
                        }
                        if book.finishedDate == nil {
                            book.finishedDate = Date()
                        }
                    }
                    HapticManager.notification(.success)
                    Task { @MainActor in
                        try? await Task.sleep(for: .milliseconds(350))
                        onComplete?()
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(AppTypography.subheadlineBold)
                        Text("Bitir")
                            .font(AppTypography.subheadlineBold)
                    }
                    .padding(.horizontal, 14)
                    .frame(height: 46)
                    .background(AppColors.secondarySurface)
                    .foregroundStyle(AppColors.success)
                    .clipShape(RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous))
                    .appSubtleBorder(radius: AppRadius.medium)
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Want To Read Content
    private var wantToReadContent: some View {
        Button {
            let animation = reduceMotion ? Animation.easeInOut(duration: 0.15) : AppAnimation.statusChange
            withAnimation(animation) {
                book.status = .reading
                book.lastReadDate = Date()
            }
            WidgetDataSyncService.shared.markBookAsActiveRead(bookId: book.id)
            HapticManager.notification(.success)
            onStartSession?()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "play.fill")
                    .font(AppTypography.subheadlineBold)
                Text("Okumaya Başla")
                    .font(AppTypography.headline)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 46)
            .background(AppColors.primary)
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous))
        }
        .buttonStyle(.plain)
        .padding(.top, 4)
    }

    // MARK: - Read Completed Content
    private var readCompletedContent: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill")
                    .font(AppTypography.headline)
                    .foregroundStyle(AppColors.success)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Kitap Tamamlandı")
                        .font(AppTypography.subheadlineBold)
                        .foregroundStyle(AppColors.textPrimary)

                    if let finishDate = book.finishedDate {
                        Text("\(finishDate.appFormattedMedium) tarihinde bitirildi")
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColors.textSecondary)
                    }
                }
                Spacer()
            }
            .padding(.top, 4)

            Button {
                let animation = reduceMotion ? Animation.easeInOut(duration: 0.15) : AppAnimation.statusChange
                withAnimation(animation) {
                    book.status = .reading
                    book.currentPage = 0
                    book.lastReadDate = Date()
                }
                WidgetDataSyncService.shared.markBookAsActiveRead(bookId: book.id)
                HapticManager.notification(.success)
                onStartSession?()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.counterclockwise")
                        .font(AppTypography.subheadlineBold)
                    Text("Yeniden Oku")
                        .font(AppTypography.headline)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .background(AppColors.secondarySurface)
                .foregroundStyle(AppColors.textPrimary)
                .clipShape(RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous))
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Did Not Finish Content
    private var didNotFinishContent: some View {
        VStack(spacing: 10) {
            HStack {
                Text("Bu kitap yarım bırakıldı.")
                    .font(AppTypography.subheadline)
                    .foregroundStyle(AppColors.textSecondary)
                Spacer()
            }

            Button {
                let animation = reduceMotion ? Animation.easeInOut(duration: 0.15) : AppAnimation.statusChange
                withAnimation(animation) {
                    book.status = .reading
                    book.lastReadDate = Date()
                }
                WidgetDataSyncService.shared.markBookAsActiveRead(bookId: book.id)
                HapticManager.notification(.success)
                onStartSession?()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "play.fill")
                        .font(AppTypography.subheadlineBold)
                    Text("Okumaya Devam Et")
                        .font(AppTypography.headline)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 46)
                .background(AppColors.primary)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous))
            }
            .buttonStyle(.plain)
        }
    }
    private func commitPageEdit() {
        if let page = Int(pageInput) {
            let wasNotRead = book.status != .read
            book.setProgress(to: page)
            if book.status == .read && wasNotRead {
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(350))
                    onComplete?()
                }
            }
        }
        isEditingPage = false
    }
}
