//
//  View+Keyboard.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 29.08.2026.
//

import SwiftUI
import UIKit

extension View {
    /// Resigns the first responder to dismiss the software keyboard
    static func dismissKeyboard() {
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder),
            to: nil,
            from: nil,
            for: nil
        )
    }

    /// Resigns the first responder to dismiss the software keyboard on tap
    func dismissKeyboardOnTap() -> some View {
        self.onTapGesture {
            Self.dismissKeyboard()
        }
    }
}
