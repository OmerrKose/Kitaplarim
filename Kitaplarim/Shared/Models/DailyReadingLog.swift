//
//  DailyReadingLog.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.10.2026.
//

import Foundation
import SwiftData

@Model
final class DailyReadingLog {
    @Attribute(.unique)
    var day: Date

    var pagesRead: Int
    var minutesRead: Int

    init(
        day: Date = Date(),
        pagesRead: Int = 0,
        minutesRead: Int = 0
    ) {
        self.day = day
        self.pagesRead = pagesRead
        self.minutesRead = minutesRead
    }
}
