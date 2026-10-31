//
//  BookDetailProgressInputView.swift
//  Kitaplarim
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

    @State private var stepTimer: Timer?
    @State private var activeDirection: StepDirection? = nil
    @State private var syncDebounceTask: Task<Void, Never>? = nil
    @State private var lastCommittedPage: Int? = nil

    private enum StepDirection {
        case minus, plus
    }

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
            stepperButton(
                direction: .minus,
                icon: "minus",
                label: "Bir sayfa geri",
                canStep: { canDecrement },
                stepAction: decrement
            )

            Spacer(minLength: 0)

            // Centered Tappable Number & Total Label: 64 / 160 sayfa
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                TextField("", text: $pageEditText, selection: $selection)
                    .keyboardType(.numberPad)
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .multilineTextAlignment(.center)
                    .foregroundStyle(isInvalidInput ? AppColors.destructive : AppColors.primaryText)
                    .focused($isFieldFocused)
                    .frame(minWidth: 50, maxWidth: 86)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(
                                isFieldFocused ? (isInvalidInput ? AppColors.destructive : AppColors.primary) : Color.clear,
                                lineWidth: 1.5
                            )
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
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

            Spacer(minLength: 0)

            // Increment Button [+]
            stepperButton(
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
            stopRepeating()
            if let task = syncDebounceTask, !task.isCancelled {
                task.cancel()
                performSyncSideEffects(wasNotRead: book.status != .read)
            }
        }
    }

    // MARK: - Stepper Button Builder
    private func stepperButton(
        direction: StepDirection,
        icon: String,
        label: String,
        canStep: @escaping () -> Bool,
        stepAction: @escaping () -> Void
    ) -> some View {
        let enabled = canStep()
        let isPressed = activeDirection == direction
        return Image(systemName: icon)
            .font(.system(size: 18, weight: .bold))
            .frame(width: 42, height: 42)
            .background(AppColors.secondarySurface)
            .foregroundStyle(enabled ? AppColors.textPrimary : AppColors.textTertiary)
            .clipShape(Circle())
            .appCapsuleBorder()
            .scaleEffect(isPressed ? 0.92 : 1.0)
            .opacity(isPressed ? 0.7 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: isPressed)
            .contentShape(Circle())
            .accessibilityElement()
            .accessibilityLabel(label)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction {
                if canStep() { stepAction() }
            }
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        guard canStep() else { return }
                        startRepeating(direction: direction, step: stepAction, canContinue: canStep)
                    }
                    .onEnded { _ in
                        stopRepeating()
                    }
            )
    }

    // MARK: - Step Actions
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

    private func stepToPage(_ next: Int) {
        let wasNotRead = book.status != .read
        pageEditText = String(next)
        isInvalidInput = false

        let animation = reduceMotion ? Animation.easeInOut(duration: 0.15) : AppAnimation.springSnappy
        withAnimation(animation) {
            book.setProgress(to: next)
        }
        HapticManager.selection()

        // Debounce side-effects ~0.6s while stepping
        syncDebounceTask?.cancel()
        syncDebounceTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(600))
            guard !Task.isCancelled else { return }
            performSyncSideEffects(wasNotRead: wasNotRead)
        }
    }

    private func startRepeating(
        direction: StepDirection,
        step: @escaping () -> Void,
        canContinue: @escaping () -> Bool
    ) {
        guard canContinue(), activeDirection == nil else { return }
        activeDirection = direction
        step()
        stepTimer?.invalidate()
        stepTimer = Timer.scheduledTimer(withTimeInterval: 0.35, repeats: false) { _ in
            Task { @MainActor in
                guard self.activeDirection == direction else { return }
                self.stepTimer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { _ in
                    Task { @MainActor in
                        if canContinue() && self.activeDirection == direction {
                            step()
                        } else {
                            self.stopRepeating()
                        }
                    }
                }
            }
        }
    }

    private func stopRepeating() {
        activeDirection = nil
        stepTimer?.invalidate()
        stepTimer = nil
    }

    // MARK: - Commit & Validation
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
        let wasNotRead = book.status != .read
        let animation = reduceMotion ? Animation.easeInOut(duration: 0.15) : AppAnimation.springSnappy
        withAnimation(animation) {
            book.setProgress(to: newPage)
        }
        pageEditText = String(newPage)
        HapticManager.notification(.success)

        syncDebounceTask?.cancel()
        performSyncSideEffects(wasNotRead: wasNotRead)
    }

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

    private func performSyncSideEffects(wasNotRead: Bool) {
        let current = book.currentPage ?? 0
        let base = lastCommittedPage ?? current
        let delta = current - base
        lastCommittedPage = current
        if delta > 0 {
            ReadingActivityRecorder.record(pagesDelta: delta, minutes: 0)
        }

        WidgetDataSyncService.shared.clearPendingPage(for: book.id)
        WidgetDataSyncService.shared.markBookAsActiveRead(bookId: book.id)
        #if canImport(ActivityKit)
        if #available(iOS 16.1, *) {
            ReadingLiveActivityService.shared.syncCurrentPageIfMatching(bookId: book.id, currentPage: book.currentPage ?? 0)
        }
        #endif
        if book.status == .read && wasNotRead {
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(350))
                onComplete?()
            }
        }
    }
}
