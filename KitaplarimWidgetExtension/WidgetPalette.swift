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
            ? UIColor(red: 0.525, green: 0.741, blue: 0.635, alpha: 1.0) // #86BDA2 bookcloth green, dark
            : UIColor(red: 0.184, green: 0.365, blue: 0.290, alpha: 1.0) // #2F5D4A bookcloth green
    })

    public static let accentGradientEnd = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.663, green: 0.827, blue: 0.737, alpha: 1.0) // #A9D3BC
            : UIColor(red: 0.247, green: 0.478, blue: 0.384, alpha: 1.0)
    })

    public static let accentSoft = accent.opacity(0.14)

    public static let accentWarm = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.878, green: 0.706, blue: 0.333, alpha: 1.0) // #E0B455 brass, dark
            : UIColor(red: 0.722, green: 0.525, blue: 0.169, alpha: 1.0) // #B8862B brass
    })

    public static let backgroundTop = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.106, green: 0.129, blue: 0.114, alpha: 1.0)
            : UIColor(red: 1.000, green: 0.988, blue: 0.961, alpha: 1.0)
    })

    public static let backgroundBottom = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.059, green: 0.071, blue: 0.063, alpha: 1.0)
            : UIColor(red: 0.941, green: 0.925, blue: 0.886, alpha: 1.0)
    })

    public static let surface = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.157, green: 0.188, blue: 0.165, alpha: 1.0)
            : UIColor.white
    })

    public static let border = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor.white.withAlphaComponent(0.10)
            : UIColor(red: 0.851, green: 0.820, blue: 0.745, alpha: 0.85)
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
