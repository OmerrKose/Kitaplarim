//
//  Date+Extensions.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 29.08.2026.
//

import Foundation

extension Date {
    /// Formats Date into user's localized full medium date format (e.g. "29 Ağustos 2026")
    var appFormattedMedium: String {
        self.formatted(Date.FormatStyle().day().month(.wide).year())
    }

    /// Formats Date into localized month and year format (e.g. "Ağustos 2026")
    var appFormattedMonthYear: String {
        self.formatted(Date.FormatStyle().month(.wide).year())
    }

    /// Formats Date into a 4-digit year string (e.g. "2026")
    var appFormattedYear: String {
        self.formatted(Date.FormatStyle().year())
    }
}

enum AppDateFormatters {
    /// Cached standard ISO/YMD DateFormatter ("yyyy-MM-dd")
    nonisolated static let isoDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter
    }()

    /// Cached localized display DateFormatter
    nonisolated static let displayDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        formatter.locale = Locale(identifier: "tr_TR")
        return formatter
    }()

    /// Cached localized medium date and time ("29 Ağu 2026 14:30:15")
    nonisolated static let mediumDateTime: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .medium
        formatter.locale = Locale(identifier: "tr_TR")
        return formatter
    }()

    /// Cached localized short date and time ("29.08.2026 14:30")
    nonisolated static let shortDateTime: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        formatter.locale = Locale(identifier: "tr_TR")
        return formatter
    }()

    /// Cached CSV export date formatter ("yyyy/MM/dd", GMT)
    nonisolated static let csvDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy/MM/dd"
        return formatter
    }()

    /// Cached backup filename timestamp formatter ("yyyy-MM-dd_HHmmss")
    nonisolated static let backupTimestamp: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd_HHmmss"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter
    }()

    /// Cached Turkish weekday abbreviation formatter ("EEE" -> Pzt, Sal, etc.)
    nonisolated static let turkishWeekdayAbbr: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "tr_TR")
        formatter.dateFormat = "EEE"
        return formatter
    }()

    /// Cached ISO8601 formatter for file timestamps
    nonisolated(unsafe) static let iso8601Filename: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withYear, .withMonth, .withDay, .withTime]
        return formatter
    }()
    /// Parses string date which can be either "yyyy-MM-dd", "yyyy-MM", or "yyyy"
    static func parseDateString(_ dateString: String?) -> Date? {
        guard let str = dateString?.trimmingCharacters(in: .whitespaces), !str.isEmpty else { return nil }

        if let date = isoDate.date(from: str) {
            return date
        }

        if let year = Int(str) {
            return Calendar.current.date(from: DateComponents(year: year))
        }

        return nil
    }
}
