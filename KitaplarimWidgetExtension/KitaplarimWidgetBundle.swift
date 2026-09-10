//
//  KitaplarimWidgetBundle.swift
//  KitaplarimWidgetExtension
//
//  Created by Ömer Köse on 31.08.2026.
//

import SwiftUI
import WidgetKit

@main
struct KitaplarimWidgetBundle: WidgetBundle {
    var body: some Widget {
        CurrentlyReadingWidget()
        ReadingGoalWidget()
        DailyQuoteWidget()
        if #available(iOS 16.1, *) {
            ReadingSessionLiveActivity()
        }
    }
}
