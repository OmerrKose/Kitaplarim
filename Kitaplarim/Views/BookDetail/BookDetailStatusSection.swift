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
                        withAnimation(AppAnimation.statusChange) {
                            book.status = status
                            if status == .read && book.finishedDate == nil {
                                book.finishedDate = Date()
                            } else if status != .read {
                                book.finishedDate = nil
                            }
                        }
                        HapticManager.selection()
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

                // Subtle Step Controls (-1 / +10)
                HStack(spacing: 6) {
                    Button {
                        withAnimation(AppAnimation.springSnappy) {
                            book.incrementProgress(by: -1)
                            pageInput = String(book.currentPage ?? 0)
                        }
                        HapticManager.impact(.light)
                    } label: {
                        Image(systemName: "minus")
                            .font(AppTypography.captionBold)
                            .frame(width: 32, height: 32)
                            .background(AppColors.secondarySurface)
                            .foregroundStyle(AppColors.textPrimary)
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .disabled((book.currentPage ?? 0) <= 0)

                    Button {
                        withAnimation(AppAnimation.springSnappy) {
                            book.incrementProgress(by: 10)
                            pageInput = String(book.currentPage ?? 0)
                        }
                        HapticManager.impact(.light)
                    } label: {
                        Text("+10")
                            .font(AppTypography.captionSmall.bold())
                            .padding(.horizontal, 8)
                            .frame(height: 32)
                            .background(AppColors.primaryLight)
                            .foregroundStyle(AppColors.primary)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(hasTotal && (book.currentPage ?? 0) >= Int(total))
                }
            }

            // Estimated Remaining Reading Time (if pace exists)
            if let paceText = book.estimatedRemainingReadingTimeText {
                HStack(spacing: 6) {
                    Image(systemName: "clock.badge.checkmark")
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.primary)
                    Text("Tahmini Kalan: \(paceText)")
                        .font(AppTypography.captionBold)
                        .foregroundStyle(AppColors.textPrimary)

                    if let pace = book.averageMinutesPerPage {
                        Text("(~\(String(format: "%.1f", pace)) dk/sf)")
                            .font(AppTypography.captionSmall)
                            .foregroundStyle(AppColors.textTertiary)
                    }
                    Spacer()
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(AppColors.primaryLight.opacity(0.6))
                .clipShape(RoundedRectangle(cornerRadius: AppRadius.small, style: .continuous))
            }

            // Primary CTA: Start / Continue Reading Session
            if let onStartSession {
                let isNotStarted = (book.currentPage ?? 0) == 0 || (book.pageCount ?? 0) == 0
                let actionColor = isNotStarted ? Color.teal : AppColors.primary
                Button {
                    onStartSession()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: isNotStarted ? "play.fill" : "timer")
                            .font(AppTypography.headline)
                        Text(isNotStarted ? "Okumaya Başla" : "Okumaya Devam Et")
                            .font(AppTypography.headline)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 46)
                    .background(actionColor)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Want To Read Content
    private var wantToReadContent: some View {
        Button {
            withAnimation(AppAnimation.statusChange) {
                book.status = .reading
            }
            HapticManager.notification(.success)
            onStartSession?()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "book.fill")
                    .font(AppTypography.subheadlineBold)
                Text("Bu Kitabı Okumaya Başla")
                    .font(AppTypography.headline)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 44)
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
                withAnimation(AppAnimation.statusChange) {
                    book.status = .reading
                    book.currentPage = 0
                }
                HapticManager.notification(.success)
                onStartSession?()
            } label: {
                Text("Yeniden Oku")
                    .font(AppTypography.subheadlineBold)
                    .foregroundStyle(AppColors.primary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 36)
                    .background(AppColors.primaryLight)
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
                withAnimation(AppAnimation.statusChange) {
                    book.status = .reading
                }
                HapticManager.notification(.success)
                onStartSession?()
            } label: {
                Text("Kaldığın Yerden Devam Et")
                    .font(AppTypography.subheadlineBold)
                    .foregroundStyle(AppColors.primary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 38)
                    .background(AppColors.primaryLight)
                    .clipShape(RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous))
            }
            .buttonStyle(.plain)
        }
    }

    private func commitPageEdit() {
        if let page = Int(pageInput) {
            book.setProgress(to: page)
        }
        isEditingPage = false
    }
}
