//
//  BookDetailProgressInputView.swift
//  Kitaplarim
//

import SwiftUI

struct BookDetailProgressInputView: View {
    @Bindable var book: Book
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
        VStack(spacing: 14) {
            // Interactive Slider for intuitive page scrubbing (when totalPages > 0)
            if let tp = totalPages, tp > 0 {
                VStack(spacing: 6) {
                    Slider(
                        value: Binding(
                            get: { Double(min(max(book.currentPage ?? 0, 0), tp)) },
                            set: { newVal in
                                let target = Int(newVal.rounded())
                                if target != (book.currentPage ?? 0) {
                                    book.setProgress(to: target)
                                    pageInput = String(target)
                                }
                            }
                        ),
                        in: 0...Double(tp),
                        step: 1
                    ) {
                        Text("Sayfa İlerlemesi")
                    } onEditingChanged: { editing in
                        if !editing {
                            HapticManager.selection()
                            if book.status == .read {
                                Task { @MainActor in
                                    try? await Task.sleep(for: .milliseconds(300))
                                    onComplete?()
                                }
                            }
                        }
                    }
                    .tint(Color.readingProgressColor(for: progress))

                    HStack {
                        Text("0. sayfa")
                            .font(AppTypography.captionSmall)
                            .foregroundStyle(AppColors.textTertiary)
                        Spacer()
                        if tp > (book.currentPage ?? 0) {
                            Text("\(tp - (book.currentPage ?? 0)) sayfa kaldı")
                                .font(AppTypography.captionBold)
                                .foregroundStyle(AppColors.textSecondary)
                        }
                        Spacer()
                        Text("\(tp). sayfa")
                            .font(AppTypography.captionSmall)
                            .foregroundStyle(AppColors.textTertiary)
                    }
                }
            }

            // Tactile Page Input Box & Quick Stepper Buttons (-1, Sayfa Input, +1, +10 sf)
            HStack(spacing: 8) {
                if isEditingPage {
                    HStack(spacing: 8) {
                        Text("Sayfa:")
                            .font(AppTypography.subheadlineBold)
                            .foregroundStyle(AppColors.textSecondary)

                        TextField("0", text: $pageInput)
                            .keyboardType(.numberPad)
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .frame(width: 84)
                            .background(AppColors.secondarySurface)
                            .clipShape(RoundedRectangle(cornerRadius: AppRadius.medium))
                            .appSubtleBorder(radius: AppRadius.medium, color: AppColors.primary)
                            .multilineTextAlignment(.center)
                            .onSubmit { commitPageEdit() }

                        if let tp = totalPages {
                            Text("/ \(tp)")
                                .font(AppTypography.subheadline)
                                .foregroundStyle(AppColors.textSecondary)
                        }

                        Spacer()

                        Button {
                            commitPageEdit()
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "checkmark")
                                Text("Uygula")
                            }
                            .font(AppTypography.captionBold)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(AppColors.primary)
                            .foregroundStyle(AppColors.onPrimary)
                            .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                } else {
                    // Clearly styled input-box button so users know they can tap to type a page
                    Button {
                        pageInput = String(book.currentPage ?? 0)
                        isEditingPage = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "character.cursor.ibeam")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(AppColors.primary)
                            Text("Sayfa \(book.currentPage ?? 0)")
                                .font(.system(.subheadline, design: .rounded).weight(.bold))
                                .monospacedDigit()
                                .foregroundStyle(AppColors.textPrimary)
                            if let tp = totalPages {
                                Text("/ \(tp)")
                                    .font(AppTypography.caption)
                                    .monospacedDigit()
                                    .foregroundStyle(AppColors.textSecondary)
                            }
                            Image(systemName: "pencil")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(AppColors.primary)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(AppColors.secondarySurface)
                        .clipShape(Capsule())
                        .appCapsuleBorder()
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Sayfa numarasını elle gir, şu anki sayfa \(book.currentPage ?? 0)")

                    Spacer(minLength: 4)

                    // Step Controls (-1, +1, +10 sf)
                    HStack(spacing: 6) {
                        Button {
                            let animation = reduceMotion ? Animation.easeInOut(duration: 0.15) : AppAnimation.springSnappy
                            withAnimation(animation) {
                                book.incrementProgress(by: -1)
                                pageInput = String(book.currentPage ?? 0)
                            }
                            HapticManager.impact(.light)
                        } label: {
                            Image(systemName: "minus")
                                .font(AppTypography.captionBold)
                                .frame(width: 34, height: 34)
                                .background(AppColors.secondarySurface)
                                .foregroundStyle(AppColors.textPrimary)
                                .clipShape(Circle())
                                .appCapsuleBorder()
                        }
                        .buttonStyle(.plain)
                        .disabled((book.currentPage ?? 0) <= 0)

                        Button {
                            let animation = reduceMotion ? Animation.easeInOut(duration: 0.15) : AppAnimation.springSnappy
                            let wasNotRead = book.status != .read
                            withAnimation(animation) {
                                book.incrementProgress(by: 1)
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
                            Image(systemName: "plus")
                                .font(AppTypography.captionBold)
                                .frame(width: 34, height: 34)
                                .background(AppColors.secondarySurface)
                                .foregroundStyle(AppColors.textPrimary)
                                .clipShape(Circle())
                                .appCapsuleBorder()
                        }
                        .buttonStyle(.plain)
                        .disabled(hasTotal && (book.currentPage ?? 0) >= Int(total))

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
                            Text("+10 sf")
                                .font(AppTypography.captionBold)
                                .monospacedDigit()
                                .padding(.horizontal, 10)
                                .frame(height: 34)
                                .background(AppColors.primary.opacity(0.12))
                                .foregroundStyle(AppColors.primary)
                                .clipShape(Capsule())
                                .appCapsuleBorder(color: AppColors.primary.opacity(0.3))
                        }
                        .buttonStyle(.plain)
                        .disabled(hasTotal && (book.currentPage ?? 0) >= Int(total))
                    }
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
        }
        .onAppear {
            pageInput = String(book.currentPage ?? 0)
        }
        .onChange(of: book.currentPage) { _, newPage in
            pageInput = String(newPage ?? 0)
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
