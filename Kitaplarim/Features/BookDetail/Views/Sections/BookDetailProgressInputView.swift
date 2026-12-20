//
//  BookDetailProgressInputView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.10.2026.
//

import SwiftUI

struct BookDetailProgressInputView: View {
    @Bindable var book: Book
    var onComplete: (() -> Void)? = nil

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var pageEditText: String = ""
    @State private var selection: TextSelection?
    @FocusState private var isFieldFocused: Bool
    @State private var isInvalidInput: Bool = false

    /// Pending debounced side-effect flush while the stepper is being tapped.
    @State private var syncDebounceTask: Task<Void, Never>? = nil
    /// Last page flushed to side effects; base for the recorded reading delta.
    @State private var lastCommittedPage: Int? = nil
    /// True when a stepper step in the current debounce burst finished the book; the row then
    /// disappears, so the onDisappear flush must still celebrate (stepper completions only).
    @State private var burstCompletedBook = false
    /// Throttles press-and-hold stepper haptics to at most once per 0.35s (T-27 K2).
    @State private var lastStepperHapticTime: ContinuousClock.Instant? = nil

    private var totalPages: Int? {
        guard let total = book.pageCount, total > 0 else { return nil }
        return total
    }

    private var canDecrement: Bool {
        let current = book.currentPage ?? 0
        return current > 0
    }

    private var canIncrement: Bool {
        let current = book.currentPage ?? 0
        if let total = totalPages {
            return current < total
        }
        return true
    }

    var body: some View {
        HStack(spacing: 12) {
            // Decrement Button [−]
            ProgressStepperButton(
                direction: .minus,
                icon: "minus",
                label: "Bir sayfa geri",
                canStep: { canDecrement },
                stepAction: decrement
            )

            Spacer(minLength: 0)

            // Centered Tappable Number & Total Label: 64 / 160 sayfa
            pageInputRow

            Spacer(minLength: 0)

            // Increment Button [+]
            ProgressStepperButton(
                direction: .plus,
                icon: "plus",
                label: "Bir sayfa ileri",
                canStep: { canIncrement },
                stepAction: increment
            )
        }
        .accessibilityElement(children: isFieldFocused ? .contain : .combine)
        .accessibilityLabel("Okuma İlerlemesi")
        .accessibilityValue(
            totalPages != nil
                ? "\(book.currentPage ?? 0) / \(totalPages!) sayfa"
                : "\(book.currentPage ?? 0) sayfa"
        )
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment:
                if canIncrement { increment() }
            case .decrement:
                if canDecrement { decrement() }
            @unknown default:
                break
            }
        }
        .accessibilityAction(named: "Sayfa numarasını düzenle") {
            isFieldFocused = true
        }
        .toolbar {
            if isFieldFocused {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Bitti") {
                        commitPageEdit()
                        isFieldFocused = false
                    }
                    .font(AppTypography.subheadlineBold)
                    .foregroundStyle(AppColors.primary)
                }
            }
        }
        .onChange(of: isFieldFocused) { wasFocused, isFocused in
            if isFocused && !wasFocused {
                pageEditText = String(book.currentPage ?? 0)
                selection = TextSelection(range: pageEditText.startIndex..<pageEditText.endIndex)
            } else if wasFocused && !isFocused {
                commitPageEdit()
            }
        }
        .onChange(of: book.currentPage) { _, newPage in
            if !isFieldFocused {
                pageEditText = String(newPage ?? 0)
            }
        }
        .onAppear {
            let current = book.currentPage ?? 0
            pageEditText = String(current)
            lastCommittedPage = current
        }
        .onDisappear {
            if let task = syncDebounceTask, !task.isCancelled {
                task.cancel()
                performSyncSideEffects(wasNotRead: burstCompletedBook)
                burstCompletedBook = false
            }
        }
    }

    // MARK: - Input Row

    private var pageInputRow: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            TextField("", text: $pageEditText, selection: $selection)
                .keyboardType(.numberPad)
                .font(.system(.largeTitle, design: .rounded, weight: .bold))
                .monospacedDigit()
                .multilineTextAlignment(.center)
                .foregroundStyle(isInvalidInput ? AppColors.destructive : AppColors.primaryText)
                .focused($isFieldFocused)
                .frame(minWidth: 50, maxWidth: 86)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(
                    RoundedRectangle(cornerRadius: AppRadius.field, style: .continuous)
                        .strokeBorder(
                            isFieldFocused ? (isInvalidInput ? AppColors.destructive : AppColors.primary) : Color.clear,
                            lineWidth: 1.5
                        )
                        .background(
                            RoundedRectangle(cornerRadius: AppRadius.field, style: .continuous)
                                .fill(isFieldFocused ? AppColors.secondarySurface : AppColors.secondarySurface.opacity(0.6))
                        )
                )
                .contentShape(Rectangle())
                .onSubmit {
                    commitPageEdit()
                    isFieldFocused = false
                }
                .onChange(of: pageEditText) { _, newValue in
                    let filtered = newValue.filter { $0.isNumber }
                    if filtered != newValue {
                        pageEditText = filtered
                    }
                }

            if let total = totalPages {
                Text("/ \(total) sayfa")
                    .font(AppTypography.subheadline)
                    .foregroundStyle(AppColors.textSecondary)
            } else {
                Text("sayfa")
                    .font(AppTypography.subheadline)
                    .foregroundStyle(AppColors.textSecondary)
            }
        }
        .accessibilityElement(children: isFieldFocused ? .contain : .ignore)
        .accessibilityLabel("Sayfa")
        .accessibilityValue(totalPages != nil ? "\(book.currentPage ?? 0) / \(totalPages!)" : "\(book.currentPage ?? 0)")
    }

    // MARK: - Step Actions

    /// Moves back one page, committing any in-progress text edit first.
    private func decrement() {
        if isFieldFocused {
            commitPageEdit()
            isFieldFocused = false
        }
        let current = book.currentPage ?? 0
        guard current > 0 else { return }
        let next = current - 1
        stepToPage(next)
    }

    /// Moves forward one page (capped at the total), committing any in-progress text edit first.
    private func increment() {
        if isFieldFocused {
            commitPageEdit()
            isFieldFocused = false
        }
        let current = book.currentPage ?? 0
        let maxPages = totalPages ?? Int.max
        guard current < maxPages else { return }
        let next = current + 1
        stepToPage(next)
    }

    /// Applies a stepper page change immediately and debounces the sync side effects.
    private func stepToPage(_ next: Int) {
        let unreadBefore = book.status != .read
        pageEditText = String(next)
        isInvalidInput = false

        let animation = AppAnimation.adaptive(AppAnimation.press, reduceMotion: reduceMotion)
        withAnimation(animation) {
            book.setProgress(to: next)
        }
        if unreadBefore && book.status == .read { burstCompletedBook = true }
        let now = ContinuousClock.now
        if let last = lastStepperHapticTime {
            if last.duration(to: now) >= .milliseconds(350) {
                HapticManager.selection()
                lastStepperHapticTime = now
            }
        } else {
            HapticManager.selection()
            lastStepperHapticTime = now
        }

        // Debounce side-effects ~0.6s while stepping
        syncDebounceTask?.cancel()
        syncDebounceTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(600))
            guard !Task.isCancelled else { return }
            performSyncSideEffects(wasNotRead: burstCompletedBook)
            burstCompletedBook = false
        }
    }

    // MARK: - Commit & Validation

    /// Validates the typed page number and applies it, or reverts on invalid input.
    private func commitPageEdit() {
        let raw = pageEditText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let newPage = Int(raw) else {
            revertInvalidPage()
            return
        }

        let maxPages = totalPages ?? Int.max
        if newPage < 0 || newPage > maxPages {
            revertInvalidPage()
            return
        }

        isInvalidInput = false
        let wasNotRead = burstCompletedBook || book.status != .read
        burstCompletedBook = false
        let animation = reduceMotion ? Animation.easeInOut(duration: 0.15) : AppAnimation.springSnappy
        withAnimation(animation) {
            book.setProgress(to: newPage)
        }
        pageEditText = String(newPage)
        HapticManager.notification(.success)

        syncDebounceTask?.cancel()
        performSyncSideEffects(wasNotRead: wasNotRead)
    }

    /// Flags the field as invalid with haptic feedback and restores the current page after a short delay.
    private func revertInvalidPage() {
        isInvalidInput = true
        HapticManager.notification(.error)
        pageEditText = String(book.currentPage ?? 0)
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(700))
            withAnimation {
                isInvalidInput = false
            }
        }
    }

    /// Runs progress recording, widget/live activity sync and completion celebration.
    private func performSyncSideEffects(wasNotRead: Bool) {
        BookProgressSyncHelper.performProgressSync(
            book: book,
            lastCommittedPage: &lastCommittedPage,
            wasNotRead: wasNotRead,
            onComplete: onComplete
        )
    }
}
