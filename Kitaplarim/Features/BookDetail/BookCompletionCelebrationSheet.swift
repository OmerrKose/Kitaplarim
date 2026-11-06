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

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppSpacing.lg) {
                    // Celebration Badge
                    VStack(spacing: 8) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 48))
                            .foregroundStyle(AppColors.success)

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
                        BookCoverView(book: book, width: 68, height: 102, cornerRadius: AppRadius.medium)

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
                    .background(AppColors.card)
                    .clipShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
                    .appSubtleBorder(radius: AppRadius.card)
                    .padding(.horizontal, AppSpacing.screenHorizontal)

                    // Rating Section
                    VStack(spacing: 8) {
                        Text("Bu kitaba puanınız:")
                            .font(AppTypography.subheadlineBold)
                            .foregroundStyle(AppColors.textPrimary)

                        StarRatingView(rating: Binding(
                            get: { book.rating ?? 0 },
                            set: {
                                book.rating = $0
                                book.updatedAt = Date()
                            }
                        ))
                    }
                    .padding(AppSpacing.cardPadding)
                    .frame(maxWidth: .infinity)
                    .background(AppColors.card)
                    .clipShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
                    .appSubtleBorder(radius: AppRadius.card)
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
                            .clipShape(RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous))
                    }
                    .padding(AppSpacing.cardPadding)
                    .background(AppColors.card)
                    .clipShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
                    .appSubtleBorder(radius: AppRadius.card)
                    .padding(.horizontal, AppSpacing.screenHorizontal)

                    // Action Buttons
                    VStack(spacing: 10) {
                        if let onShare {
                            Button {
                                saveNotes()
                                dismiss()
                                Task { @MainActor in
                                    try? await Task.sleep(for: .milliseconds(350))
                                    onShare()
                                }
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "sparkles.rectangle.stack")
                                    Text("Bitirdim Kartı Paylaş")
                                }
                                .font(AppTypography.subheadlineBold)
                                .frame(maxWidth: .infinity)
                                .frame(height: 44)
                                .background(AppColors.secondarySurface)
                                .foregroundStyle(AppColors.accent)
                                .clipShape(RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                        Button {
                            saveNotes()
                            dismiss()
                        } label: {
                            Text("Tamamla")
                                .font(AppTypography.headline)
                                .frame(maxWidth: .infinity)
                                .frame(height: 48)
                                .background(AppColors.primaryFill)
                                .foregroundStyle(AppColors.onPrimaryFill)
                                .clipShape(RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous))
                        }
                        .buttonStyle(.plain)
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
