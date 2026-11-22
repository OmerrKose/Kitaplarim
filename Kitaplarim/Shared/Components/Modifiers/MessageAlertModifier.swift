//
//  MessageAlertModifier.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 22.11.2026.
//

import SwiftUI

extension View {
    /// Shows a single-button alert while `message` is non-nil; dismissing it sets `message` back to nil.
    func messageAlert(_ title: String, message: Binding<String?>, buttonTitle: String = "Tamam") -> some View {
        alert(
            title,
            isPresented: Binding(
                get: { message.wrappedValue != nil },
                set: { if !$0 { message.wrappedValue = nil } }
            )
        ) {
            Button(buttonTitle, role: .cancel) {}
        } message: {
            Text(message.wrappedValue ?? "")
        }
    }
}
