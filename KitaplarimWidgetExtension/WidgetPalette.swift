//
//  WidgetPalette.swift
//  KitaplarimWidgetExtension
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI
import UIKit

public enum WidgetPalette {
    public static let accent = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.820, green: 0.455, blue: 0.498, alpha: 1.0) // #D1747F luminous rose-burgundy
            : UIColor(red: 0.478, green: 0.149, blue: 0.196, alpha: 1.0) // #7A2632 classic burgundy
    })

    public static let accentGradientEnd = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.902, green: 0.600, blue: 0.440, alpha: 1.0)
            : UIColor(red: 0.640, green: 0.240, blue: 0.280, alpha: 1.0)
    })

    public static let accentSoft = accent.opacity(0.14)

    public static let accentWarm = Color(red: 0.85, green: 0.52, blue: 0.24)

    public static let backgroundTop = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.125, green: 0.110, blue: 0.098, alpha: 1.0)
            : UIColor(red: 0.984, green: 0.973, blue: 0.953, alpha: 1.0)
    })

    public static let backgroundBottom = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.086, green: 0.075, blue: 0.067, alpha: 1.0)
            : UIColor(red: 0.949, green: 0.929, blue: 0.894, alpha: 1.0)
    })

    public static let surface = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.165, green: 0.145, blue: 0.129, alpha: 1.0)
            : UIColor.white
    })

    public static let border = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor.white.withAlphaComponent(0.10)
            : UIColor(red: 0.855, green: 0.824, blue: 0.769, alpha: 0.85)
    })

    public static let track = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor.white.withAlphaComponent(0.12)
            : UIColor.black.withAlphaComponent(0.08)
    })

    public static var paperBackground: some View {
        LinearGradient(
            colors: [backgroundTop, backgroundBottom],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}
