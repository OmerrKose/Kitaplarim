//
//  ReminderWeekday.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.10.2026.
//

import Foundation

public struct DailyReminderScheduleItem: Equatable, Sendable {
    public let identifier: String
    public let date: Date
    public let dateComponents: DateComponents

    public init(identifier: String, date: Date, dateComponents: DateComponents) {
        self.identifier = identifier
        self.date = date
        self.dateComponents = dateComponents
    }
}

nonisolated public struct ReminderWeekday: OptionSet, Sendable, Equatable, Hashable {
    public let rawValue: Int

    public init(rawValue: Int) {
        self.rawValue = rawValue
    }

    public static let monday    = ReminderWeekday(rawValue: 1 << 0) // 1
    public static let tuesday   = ReminderWeekday(rawValue: 1 << 1) // 2
    public static let wednesday = ReminderWeekday(rawValue: 1 << 2) // 4
    public static let thursday  = ReminderWeekday(rawValue: 1 << 3) // 8
    public static let friday    = ReminderWeekday(rawValue: 1 << 4) // 16
    public static let saturday  = ReminderWeekday(rawValue: 1 << 5) // 32
    public static let sunday    = ReminderWeekday(rawValue: 1 << 6) // 64

    public static let all: ReminderWeekday = [
        .monday, .tuesday, .wednesday, .thursday, .friday, .saturday, .sunday
    ] // 127

    /// Turkish week starting Monday
    public static let allCases: [ReminderWeekday] = [
        .monday, .tuesday, .wednesday, .thursday, .friday, .saturday, .sunday
    ]

    public var shortName: String {
        switch self {
        case .monday: return "Pzt"
        case .tuesday: return "Sal"
        case .wednesday: return "Çar"
        case .thursday: return "Per"
        case .friday: return "Cum"
        case .saturday: return "Cmt"
        case .sunday: return "Paz"
        default: return ""
        }
    }

    public var fullName: String {
        switch self {
        case .monday: return "Pazartesi"
        case .tuesday: return "Salı"
        case .wednesday: return "Çarşamba"
        case .thursday: return "Perşembe"
        case .friday: return "Cuma"
        case .saturday: return "Cumartesi"
        case .sunday: return "Pazar"
        default: return ""
        }
    }

    public static func from(calendarWeekday: Int) -> ReminderWeekday? {
        switch calendarWeekday {
        case 1: return .sunday
        case 2: return .monday
        case 3: return .tuesday
        case 4: return .wednesday
        case 5: return .thursday
        case 6: return .friday
        case 7: return .saturday
        default: return nil
        }
    }

    public static func from(date: Date, calendar: Calendar = .current) -> ReminderWeekday {
        let weekday = calendar.component(.weekday, from: date)
        return from(calendarWeekday: weekday) ?? .monday
    }

    public func contains(date: Date, calendar: Calendar = .current) -> Bool {
        let day = Self.from(date: date, calendar: calendar)
        return self.contains(day)
    }

    public var summaryDescription: String {
        if self == .all {
            return "Her gün"
        }
        let names = Self.allCases.filter { self.contains($0) }.map(\.shortName)
        return names.joined(separator: ", ")
    }

    public func summaryText(hour: Int, minute: Int) -> String {
        let timeString = String(format: "%02d:%02d", hour, minute)
        if self == .all {
            return "Her gün \(timeString)"
        } else {
            return "\(summaryDescription) · \(timeString)"
        }
    }
}
