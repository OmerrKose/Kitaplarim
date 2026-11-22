//
//  CardPressButtonStyle.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 22.11.2026.
//

import SwiftUI

struct CardPressButtonStyle: ButtonStyle {
    var pressedOpacity: Double = 0.88
    var pressedScale: CGFloat = 1.0

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? pressedOpacity : 1.0)
            .scaleEffect(configuration.isPressed ? pressedScale : 1.0)
            .animation(.easeInOut(duration: 0.12), value: configuration.isPressed)
    }
}
