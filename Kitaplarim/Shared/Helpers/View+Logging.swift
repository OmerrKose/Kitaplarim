//
//  View+Logging.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 28.08.2026.
//

import SwiftUI

extension View {
    /// Logs view appearance to console for easy debugging
    func logViewAppearance(_ viewName: String) -> some View {
        self.onAppear {
            #if DEBUG
            print("📱 [View Appeared] \(viewName).swift")
            #endif
        }
    }
}
