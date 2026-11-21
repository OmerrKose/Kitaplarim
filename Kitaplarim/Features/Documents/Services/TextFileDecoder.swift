//
//  TextFileDecoder.swift
//  Kitaplarim
//

import Foundation

/// Decodes plain-text files of unknown encoding. Turkish texts are often saved as Windows-1254
/// or ISO-8859-9 by older editors, so those are tried before falling back to lossy UTF-8.
nonisolated enum TextFileDecoder {
    static func decode(_ data: Data) -> String {
        if data.starts(with: [0xEF, 0xBB, 0xBF]),
           let text = String(data: data.dropFirst(3), encoding: .utf8) {
            return text
        }
        if data.starts(with: [0xFF, 0xFE]) || data.starts(with: [0xFE, 0xFF]),
           let text = String(data: data, encoding: .utf16) {
            return text
        }
        if let text = String(data: data, encoding: .utf8) {
            return text
        }
        for encoding in [windows1254, .isoLatin9Turkish] {
            if let text = String(data: data, encoding: encoding) {
                return text
            }
        }
        return String(decoding: data, as: UTF8.self)
    }

    private static let windows1254 = String.Encoding(
        rawValue: CFStringConvertEncodingToNSStringEncoding(CFStringEncoding(CFStringEncodings.windowsLatin5.rawValue))
    )
}

private extension String.Encoding {
    nonisolated static let isoLatin9Turkish = String.Encoding(
        rawValue: CFStringConvertEncodingToNSStringEncoding(CFStringEncoding(CFStringEncodings.isoLatin5.rawValue))
    )
}
