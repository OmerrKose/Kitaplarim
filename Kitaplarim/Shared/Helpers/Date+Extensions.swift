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
    static let isoDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter
    }()

    /// Cached localized display DateFormatter
    static let displayDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        formatter.locale = Locale(identifier: "tr_TR")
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
