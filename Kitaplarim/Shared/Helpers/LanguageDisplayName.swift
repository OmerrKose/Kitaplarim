//
//  LanguageDisplayName.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 26.10.2026.
//

import Foundation

public enum LanguageDisplayName {
    private static let turkishLocale = Locale(identifier: "tr_TR")

    /// Maps ISO 639-2/B (bibliographic) codes to ISO 639-2/T (terminology) codes
    /// so Apple's locale database can resolve standard localized language names.
    private static let bibliographicToTerminology: [String: String] = [
        "ger": "deu",
        "fre": "fra",
        "dut": "nld",
        "chi": "zho",
        "cze": "ces",
        "gre": "ell",
        "per": "fas",
        "rum": "ron",
        "slo": "slk",
        "ice": "isl",
        "mac": "mkd",
        "may": "msa",
        "alb": "sqi",
        "arm": "hye",
        "geo": "kat",
        "baq": "eus",
        "bur": "mya",
        "tib": "bod",
        "wel": "cym"
    ]

    /// Resolves a language code (e.g. "tur", "eng", "ger") to its localized display name in Turkish.
    /// Falls back to the uppercased code if no localized name is found.
    public static func name(for code: String) -> String {
        let trimmed = code.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return code }

        let lower = trimmed.lowercased()
        let lookupCode = bibliographicToTerminology[lower] ?? lower

        // 1) Direct 3-letter lookup
        var localized = turkishLocale.localizedString(forLanguageCode: lookupCode)

        // 2) If nil, try 2-letter code via Locale.Language
        if localized == nil {
            let language = Locale.Language(identifier: lookupCode)
            if let twoLetter = language.languageCode?.identifier {
                localized = turkishLocale.localizedString(forLanguageCode: twoLetter)
            }
        }

        if let localized, !localized.isEmpty {
            let firstLetter = localized.prefix(1).uppercased(with: turkishLocale)
            let remainder = localized.dropFirst()
            return firstLetter + remainder
        }

        return trimmed.uppercased(with: turkishLocale)
    }

    /// Formats an array of language codes into a human-readable localized string.
    public static func formattedList(for codes: [String], separator: String = ", ") -> String {
        codes.map { name(for: $0) }.joined(separator: separator)
    }
}
