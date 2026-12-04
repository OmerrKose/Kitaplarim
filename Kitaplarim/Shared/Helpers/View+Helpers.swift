//
//  View+Helpers.swift
//  Kitaplarim
//
//  Consolidated SwiftUI View helpers (logging, keyboard dismissal, conditional modifiers).
//

import SwiftUI
import UIKit

// MARK: - Logging

extension View {
    /// Logs view appearance to console for easy debugging.
    func logViewAppearance(_ viewName: String) -> some View {
        self.onAppear {
            AppLog.ui.debug("View appeared: \(viewName, privacy: .public)")
        }
    }
}

// MARK: - Keyboard

extension View {
    /// Resigns the first responder to dismiss the software keyboard.
    static func dismissKeyboard() {
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder),
            to: nil,
            from: nil,
            for: nil
        )
    }

    /// Resigns the first responder to dismiss the software keyboard on tap.
    func dismissKeyboardOnTap() -> some View {
        self.onTapGesture {
            Self.dismissKeyboard()
        }
    }
}

// MARK: - Conditional Modifiers

extension View {
    @ViewBuilder
    func searchableIf(
        _ condition: Bool,
        text: Binding<String>,
        placement: SearchFieldPlacement = .navigationBarDrawer(displayMode: .automatic),
        prompt: LocalizedStringKey
    ) -> some View {
        if condition {
            self.searchable(text: text, placement: placement, prompt: prompt)
        } else {
            self
        }
    }

    @ViewBuilder
    func contextMenuIf<M: View>(_ condition: Bool, @ViewBuilder menuItems: () -> M) -> some View {
        if condition {
            self.contextMenu(menuItems: menuItems)
        } else {
            self
        }
    }
}
