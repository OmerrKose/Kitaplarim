//
//  KitaplarimWidgetBundle.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.08.2026.
//

import SwiftUI
import WidgetKit

public struct KitaplarimWidgetBundle: WidgetBundle {
    public init() {}

    public var body: some Widget {
        CurrentlyReadingWidget()
        ReadingGoalWidget()
        DailyQuoteWidget()
    }
}
