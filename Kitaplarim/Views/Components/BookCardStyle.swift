//
//  BookCardStyle.swift
//  Kitaplarim
//

import SwiftUI

struct BookCardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(Color(uiColor: .systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .shadow(color: .black.opacity(0.04), radius: 8, x: 0, y: 4)
    }
}

extension View {
    func bookCardStyle() -> some View {
        self.modifier(BookCardStyle())
    }
}
