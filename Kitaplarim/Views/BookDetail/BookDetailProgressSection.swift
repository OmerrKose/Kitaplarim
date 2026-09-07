//
//  BookDetailProgressSection.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.09.2026.
//

import SwiftUI

struct BookDetailProgressSection: View {
    @Bindable var book: Book
    let onStartSession: () -> Void

    @State private var pageInput: String = ""

    private var totalPages: Int? { book.pageCount }
    private var current: Double { Double(book.currentPage ?? 0) }
    private var total: Double { Double(totalPages ?? 0) }
    private var hasTotal: Bool { total > 0 }
    private var progress: Double { hasTotal ? (current / total) : 0.0 }

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            // Header
            HStack {
                Label(LocalizedStringKey("Reading Progress"), systemImage: "book.pages")
                    .font(.headline)
                    .foregroundStyle(AppColors.primaryText)

                Spacer()

                if hasTotal {
                    Text("%\(Int(progress * 100))")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Color.readingProgressColor(for: progress))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.readingProgressColor(for: progress).opacity(0.12))
                        .clipShape(Capsule())
                }
            }

            // Progress Bar & Slider
            if hasTotal {
                VStack(spacing: AppSpacing.xs) {
                    ProgressView(value: progress)
                        .tint(Color.readingProgressColor(for: progress))

                    Slider(
                        value: Binding(
                            get: { current },
                            set: { newVal in
                                let page = Int(newVal)
                                book.setProgress(to: page)
                                pageInput = String(page)
                            }
                        ),
                        in: 0...total,
                        step: 1
                    )
                    .tint(Color.readingProgressColor(for: progress))
                }
            }

            // Quick Page Input & Total
            HStack(spacing: AppSpacing.sm) {
                TextField("0", text: $pageInput)
                    .keyboardType(.numberPad)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 84)
                    .multilineTextAlignment(.center)
                    .onChange(of: pageInput) { _, val in
                        if let n = Int(val) {
                            book.setProgress(to: n)
                        } else if val.isEmpty {
                            book.setProgress(to: 0)
                        }
                    }

                if let tp = totalPages {
                    Text("/ \(tp) sayfa")
                        .font(.subheadline)
                        .foregroundStyle(AppColors.secondaryText)
                }

                Spacer()

                // Quick -1 / +1 step buttons
                HStack(spacing: 6) {
                    Button {
                        book.incrementProgress(by: -1)
                        pageInput = String(book.currentPage ?? 0)
                    } label: {
                        Image(systemName: "minus")
                            .font(.caption.weight(.bold))
                            .frame(width: 30, height: 30)
                            .background(Color(.tertiarySystemFill))
                            .clipShape(Circle())
                    }
                    .disabled((book.currentPage ?? 0) <= 0)

                    Button {
                        book.incrementProgress(by: 1)
                        pageInput = String(book.currentPage ?? 0)
                    } label: {
                        Image(systemName: "plus")
                            .font(.caption.weight(.bold))
                            .frame(width: 30, height: 30)
                            .background(Color(.tertiarySystemFill))
                            .clipShape(Circle())
                    }
                    .disabled(hasTotal && (book.currentPage ?? 0) >= Int(total))
                }
                .buttonStyle(.plain)
            }

            // Estimated Remaining Reading Time
            if let paceText = book.estimatedRemainingReadingTimeText {
                HStack(spacing: AppSpacing.xs) {
                    Image(systemName: "clock.badge.checkmark")
                        .foregroundStyle(AppColors.accent)
                    Text("Tahmini Kalan Süre: \(paceText)")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(AppColors.primaryText)

                    if let pace = book.averageMinutesPerPage {
                        Text("(~ \(String(format: "%.1f", pace)) dk/sayfa)")
                            .font(.caption2)
                            .foregroundStyle(AppColors.secondaryText)
                    }
                    Spacer()
                }
                .padding(.horizontal, AppSpacing.sm)
                .padding(.vertical, AppSpacing.xs)
                .background(AppColors.accent.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: AppRadius.small, style: .continuous))
            }

            // Start Reading Session Button
            Button {
                onStartSession()
            } label: {
                HStack(spacing: AppSpacing.xs) {
                    Image(systemName: "timer")
                    Text("Okuma Seansı Başlat")
                }
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity)
                .frame(height: 44)
            }
            .buttonStyle(.borderedProminent)
            .tint(AppColors.accent)
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.medium, style: .continuous))
        }
        .onAppear {
            pageInput = String(book.currentPage ?? 0)
        }
        .onChange(of: book.currentPage) { _, newPage in
            let pageStr = String(newPage ?? 0)
            if pageInput != pageStr {
                pageInput = pageStr
            }
        }
    }
}
