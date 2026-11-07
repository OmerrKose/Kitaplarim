//
//  BookCardLayoutStyle.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import Foundation

public enum BookCardLayoutStyle: String, CaseIterable, Identifiable {
    case standard = "Klasik"
    case poster   = "Büyük Kapak"
    case compact  = "Kompakt"

    public var id: String { rawValue }

    public var icon: String {
        switch self {
        case .standard: return "rectangle.portrait"
        case .poster:   return "rectangle.portrait.fill"
        case .compact:  return "rectangle.grid.1x2"
        }
    }
}
