//
//  BookCompletionCelebrationSheet.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 02.11.2026.
//

import SwiftUI

struct BookCompletionCelebrationSheet: View {
    @Bindable var book: Book
    var onShare: (() -> Void)? = nil
    @Environment(\.dismiss) private var dismiss

    @State private var personalNotes: String = ""
    /// Drives the one-time seal entrance; the only celebratory motion in the app.
    @State private var sealShown = false
    @State private var shouldShareAfterDismiss = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppSpacing.lg) {
                    // Celebration Badge
                    VStack(spacing: 8) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 48))
                            .foregroundStyle(AppColors.success)
                            .scaleEffect(sealShown || reduceMotion ? 1 : 0.6)
                            .rotationEffect(.degrees(sealShown || reduceMotion ? 0 : -18))
                            .opacity(sealShown ? 1 : 0)
                            .symbolEffect(.bounce, options: .nonRepeating, isActive: sealShown && !reduceMotion)

                        Text("Tebrikler!")
                            .font(AppTypography.title)
                            .foregroundStyle(AppColors.textPrimary)

                        Text("Bu kitabı başarıyla tamamladınız.")
                            .font(AppTypography.subheadline)
                            .foregroundStyle(AppColors.textSecondary)
                    }
                    .padding(.top, AppSpacing.md)

                    // Book Cover & Summary
                    HStack(spacing: 16) {
                        BookCoverView(book: book, width: 68, height: 102)

                        VStack(alignment: .leading, spacing: 4) {
                            Text(book.title)
                                .font(AppTypography.headline)
                                .foregroundStyle(AppColors.textPrimary)
                                .lineLimit(2)

                            if let author = book.authors.first {
                                Text(author)
                                    .font(AppTypography.subheadline)
                                    .foregroundStyle(AppColors.textSecondary)
                                    .lineLimit(1)
                            }

                            if let pages = book.pageCount {
                                Text("\(pages) sayfa okundu")
                                    .font(AppTypography.captionSmall)
                                    .foregroundStyle(AppColors.textTertiary)
                                    .padding(.top, 2)
                            }
                        }
                        Spacer()
                    }
                    .padding(AppSpacing.cardPadding)
                    .appCardSurface(shadow: false)
                    .padding(.horizontal, AppSpacing.screenHorizontal)

                    // Rating Section
                    VStack(spacing: 8) {
                        Text("Bu kitaba puanınız:")
                            .font(AppTypography.subheadlineBold)
                            .foregroundStyle(AppColors.textPrimary)

                        StarRatingView(rating: Binding(
                            get: { book.rating ?? 0 },
                            set: {
                                book.rating = $0 > 0 ? $0 : nil
                                book.updatedAt = Date()
                            }
                        ))
                    }
                    .padding(AppSpacing.cardPadding)
                    .frame(maxWidth: .infinity)
                    .appCardSurface(shadow: false)
                    .padding(.horizontal, AppSpacing.screenHorizontal)

                    // Notes Section
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Kapanış Düşüncesi / Notunuz:")
                            .font(AppTypography.subheadlineBold)
                            .foregroundStyle(AppColors.textPrimary)

                        TextField("Kitap hakkında ne düşünüyorsunuz?", text: $personalNotes, axis: .vertical)
                            .lineLimit(3...5)
                            .padding(10)
                            .background(AppColors.secondarySurface)
                            .clipShape(RoundedRectangle(cornerRadius: AppRadius.md, style: .continuous))
                    }
                    .padding(AppSpacing.cardPadding)
                    .appCardSurface(shadow: false)
                    .padding(.horizontal, AppSpacing.screenHorizontal)

                    // Action Buttons
                    VStack(spacing: 10) {
                        if let onShare {
                            Button {
                                saveNotes()
                                shouldShareAfterDismiss = true
                                dismiss()
                            } label: {
                                Label("Bitirdim Kartı Paylaş", systemImage: "sparkles.rectangle.stack")
                            }
                            .buttonStyle(ActionButtonStyle(prominence: .tinted, height: 44))
                        }
                        Button {
                            saveNotes()
                            dismiss()
                        } label: {
                            Text("Tamamla")
                        }
                        .buttonStyle(ActionButtonStyle())
                    }
                    .padding(.horizontal, AppSpacing.screenHorizontal)
                    .padding(.top, AppSpacing.xs)

                    Spacer(minLength: 20)
                }
            }
            .background(AppColors.background)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        saveNotes()
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(AppColors.textSecondary)
                            .frame(width: 32, height: 32)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .presentationDragIndicator(.visible)
            .onAppear {
                personalNotes = book.personalNotes ?? ""
                HapticManager.notification(.success)
                withAnimation(AppAnimation.adaptive(.spring(duration: 0.5, bounce: 0.3).delay(0.15), reduceMotion: reduceMotion)) {
                    sealShown = true
                }
            }
            .onDisappear {
                if shouldShareAfterDismiss {
                    shouldShareAfterDismiss = false
                    onShare?()
                }
            }
        }
    }

    private func saveNotes() {
        let trimmed = personalNotes.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            book.personalNotes = trimmed
            book.updatedAt = Date()
        }
    }
}
