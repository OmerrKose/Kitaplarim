//
//  ToastView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.08.2026.
//

import SwiftUI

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
        case .success: return .green
        case .error:   return .red
        case .warning: return .orange
        case .info:    return .blue
        }
    }
}

struct ToastMessage: Equatable, Identifiable {
    let id = UUID()
    let message: String
    let type: ToastType
    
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
                .font(AppFonts.subheadline)
                .foregroundStyle(.primary)
                .lineLimit(2)
            
            Spacer()
            
            Button {
                onDismiss?()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, AppSpacing.md)
        .padding(.vertical, AppSpacing.sm + 2)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: AppRadius.md))
        .shadow(color: .black.opacity(0.12), radius: 8, x: 0, y: 4)
        .padding(.horizontal, AppSpacing.md)
    }
}

// MARK: - Toast Modifier

struct ToastModifier: ViewModifier {
    @Binding var toast: ToastMessage?
    
    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                if let toast {
                    ToastView(toast: toast) {
                        withAnimation(AppAnimation.easeOut) { self.toast = nil }
                    }
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .onAppear {
                        Task { @MainActor in
                            try? await Task.sleep(for: .seconds(3))
                            withAnimation(AppAnimation.easeOut) { self.toast = nil }
                        }
                    }
                    .padding(.top, 8)
                }
            }
            .animation(AppAnimation.spring, value: toast)
    }
}

extension View {
    func toast(_ toast: Binding<ToastMessage?>) -> some View {
        modifier(ToastModifier(toast: toast))
    }
}
