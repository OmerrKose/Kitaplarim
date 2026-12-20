//
//  ToastView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.08.2026.
//

import SwiftUI
import Observation

enum ToastType {
    case success, error, warning, info
    
    var icon: String {
        switch self {
        case .success: return "checkmark.circle.fill"
        case .error:   return "xmark.circle.fill"
        case .warning: return "exclamationmark.triangle.fill"
        case .info:    return "info.circle.fill"
        }
    }
    
    var color: Color {
        switch self {
        case .success: return AppColors.success
        case .error:   return AppColors.destructive
        case .warning: return AppColors.warning
        case .info:    return AppColors.info
        }
    }
}

struct ToastMessage: Equatable, Identifiable {
    let id = UUID()
    let message: String
    let type: ToastType
    let actionTitle: String?
    let onAction: (() -> Void)?

    init(
        message: String,
        type: ToastType,
        actionTitle: String? = nil,
        onAction: (() -> Void)? = nil
    ) {
        self.message = message
        self.type = type
        self.actionTitle = actionTitle
        self.onAction = onAction
    }

    static func == (lhs: ToastMessage, rhs: ToastMessage) -> Bool { lhs.id == rhs.id }
}

struct ToastView: View {
    let toast: ToastMessage
    var onDismiss: (() -> Void)? = nil
    
    var body: some View {
        HStack(spacing: AppSpacing.sm) {
            Image(systemName: toast.type.icon)
                .foregroundStyle(toast.type.color)
                .font(.system(size: 18, weight: .semibold))
            
            Text(toast.message)
                .font(AppTypography.subheadline)
                .foregroundStyle(.primary)
                .lineLimit(2)
            
            Spacer()

            if let actionTitle = toast.actionTitle, let onAction = toast.onAction {
                Button {
                    onAction()
                    onDismiss?()
                } label: {
                    Text(actionTitle)
                        .font(AppTypography.subheadlineBold)
                        .foregroundStyle(AppColors.primary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.plain)
            }

            Button {
                onDismiss?()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Kapat")
        }
        .padding(.leading, AppSpacing.md)
        .padding(.trailing, AppSpacing.xs)
        .padding(.vertical, AppSpacing.xxs)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: AppRadius.md))
        .shadow(color: .black.opacity(0.12), radius: 8, x: 0, y: 4)
        .padding(.horizontal, AppSpacing.md)
    }
}

// MARK: - Toast Modifier

struct ToastModifier: ViewModifier {
    @Binding var toast: ToastMessage?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                if let toast {
                    ToastView(toast: toast) {
                        withAnimation(AppAnimation.adaptive(AppAnimation.easeOut, reduceMotion: reduceMotion)) {
                            self.toast = nil
                        }
                    }
                    .id(toast.id)
                    .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
                    // Keyed by id: a newer toast restarts the timer instead of being cut short by the old one.
                    .task(id: toast.id) {
                        let duration: Double = toast.actionTitle != nil ? 4.5 : 3.0
                        try? await Task.sleep(for: .seconds(duration))
                        guard !Task.isCancelled, self.toast?.id == toast.id else { return }
                        withAnimation(AppAnimation.adaptive(AppAnimation.easeOut, reduceMotion: reduceMotion)) {
                            self.toast = nil
                        }
                    }
                    .padding(.top, 8)
                }
            }
            .animation(AppAnimation.adaptive(AppAnimation.spring, reduceMotion: reduceMotion), value: toast)
    }
}

extension View {
    func toast(_ toast: Binding<ToastMessage?>) -> some View {
        modifier(ToastModifier(toast: toast))
    }
}

// MARK: - Blocking Loading Overlay

@Observable @MainActor
final class BlockingLoadingCenter {
    static let shared = BlockingLoadingCenter()
    private(set) var activeCount = 0
    var isActive: Bool { activeCount > 0 }
    func begin() { activeCount += 1 }
    func end() { activeCount = max(0, activeCount - 1) }
}

struct BlockingLoadingModifier: ViewModifier {
    let isPresented: Bool

    func body(content: Content) -> some View {
        content
            .overlay {
                if isPresented {
                    ZStack {
                        Color.black.opacity(0.25)
                            .ignoresSafeArea()
                            .contentShape(Rectangle())
                            .onTapGesture { /* swallow touches */ }

                        VStack(spacing: 12) {
                            ProgressView()
                                .controlSize(.regular)
                        }
                        .padding(20)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
                        .accessibilityElement(children: .combine)
                        .accessibilityLabel("Yükleniyor")
                    }
                    .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.2), value: isPresented)
    }
}

extension View {
    /// Dims the screen (Color.black.opacity(0.25)), shows a centered ProgressView card, and blocks all touches beneath while `isPresented` is true.
    func blockingLoading(_ isPresented: Bool) -> some View {
        modifier(BlockingLoadingModifier(isPresented: isPresented))
    }
}
