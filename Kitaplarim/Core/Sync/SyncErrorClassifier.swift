//
//  SyncErrorClassifier.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 06.11.2026.
//

import Foundation

nonisolated public enum SyncErrorCategory: Equatable, Sendable {
    case transport(URLError.Code)
    case http(statusCode: Int, bodySnippet: String)
    case decoding(details: String, codingPath: String)
    case other(String)
}

nonisolated public struct SyncErrorClassifier: Sendable {
    /// URLError codes strictly considered transport failures
    public static let transportCodes: Set<URLError.Code> = [
        .cannotConnectToHost,
        .cannotFindHost,
        .timedOut,
        .networkConnectionLost,
        .notConnectedToInternet,
        .dnsLookupFailed,
        .secureConnectionFailed
    ]

    public static func isTransportError(_ error: Error) -> Bool {
        if let syncErr = error as? SyncClientError, case .transport(let code, _) = syncErr {
            return transportCodes.contains(code)
        }
        if let urlError = error as? URLError {
            return transportCodes.contains(urlError.code)
        }
        let nsError = error as NSError
        if nsError.domain == NSURLErrorDomain {
            let code = URLError.Code(rawValue: nsError.code)
            return transportCodes.contains(code)
        }
        if let underlying = nsError.userInfo[NSUnderlyingErrorKey] as? Error {
            return isTransportError(underlying)
        }
        return false
    }

    public static func classify(_ error: Error) -> SyncErrorCategory {
        if let syncError = error as? SyncClientError {
            switch syncError {
            case .http(let statusCode, let bodySnippet):
                return .http(statusCode: statusCode, bodySnippet: bodySnippet)
            case .decoding(let details, let codingPath):
                return .decoding(details: details, codingPath: codingPath)
            case .transport(let code, _):
                if transportCodes.contains(code) {
                    return .transport(code)
                }
                return .other("Transport error: \(code.rawValue)")
            }
        }

        if let decodingError = error as? DecodingError {
            let (details, path) = describeDecodingError(decodingError)
            return .decoding(details: details, codingPath: path)
        }

        if let urlError = error as? URLError {
            if transportCodes.contains(urlError.code) {
                return .transport(urlError.code)
            }
            return .other(urlError.localizedDescription)
        }

        let nsError = error as NSError
        if nsError.domain == NSURLErrorDomain {
            let code = URLError.Code(rawValue: nsError.code)
            if transportCodes.contains(code) {
                return .transport(code)
            }
        }
        if let underlying = nsError.userInfo[NSUnderlyingErrorKey] as? Error, isTransportError(underlying) {
            if let urlErr = underlying as? URLError {
                return .transport(urlErr.code)
            }
            let code = URLError.Code(rawValue: (underlying as NSError).code)
            if transportCodes.contains(code) {
                return .transport(code)
            }
        }

        if let appError = error as? AppError {
            switch appError {
            case .httpError(let code):
                return .http(statusCode: code, bodySnippet: "")
            case .decodingFailed(let underlying):
                if let dec = underlying as? DecodingError {
                    let (details, path) = describeDecodingError(dec)
                    return .decoding(details: details, codingPath: path)
                }
                return .decoding(details: underlying?.localizedDescription ?? "Veri çözümlenemedi", codingPath: "")
            case .networkUnavailable:
                return .transport(.notConnectedToInternet)
            case .timedOut:
                return .transport(.timedOut)
            default:
                break
            }
        }

        return .other(error.localizedDescription)
    }

    public static func userFacingErrorMessage(for category: SyncErrorCategory) -> String {
        switch category {
        case .transport(let code):
            switch code {
            case .notConnectedToInternet:
                return "Eşitleme başarısız: İnternet bağlantısı yok"
            case .timedOut:
                return "Eşitleme başarısız: Bağlantı zaman aşımına uğradı"
            case .cannotConnectToHost, .cannotFindHost, .dnsLookupFailed:
                return "Eşitleme başarısız: Sunucuya ulaşılamıyor"
            case .networkConnectionLost:
                return "Eşitleme başarısız: Ağ bağlantısı koptu"
            case .secureConnectionFailed:
                return "Eşitleme başarısız: Güvenli bağlantı kurulamadı"
            default:
                return "Eşitleme başarısız: Ağ bağlantı hatası"
            }
        case .http(let statusCode, _):
            switch statusCode {
            case 400:
                return "Eşitleme başarısız: Geçersiz veri isteği (HTTP 400)"
            case 401, 403:
                return "Eşitleme başarısız: Erişim yetkisi reddedildi (HTTP \(statusCode))"
            case 404:
                return "Eşitleme başarısız: Eşitleme servisi bulunamadı (HTTP 404)"
            case 429:
                return "Eşitleme başarısız: Çok fazla istek gönderildi (HTTP 429)"
            case 500...599:
                return "Eşitleme başarısız: Sunucu hatası (HTTP \(statusCode))"
            default:
                return "Eşitleme başarısız: Sunucu yanıtı (HTTP \(statusCode))"
            }
        case .decoding:
            return "Eşitleme başarısız: Sunucu veri biçimi uyumsuz"
        case .other(let message):
            let trimmed = message.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty {
                return "Eşitleme başarısız: Beklenmeyen bir hata oluştu"
            }
            return "Eşitleme başarısız: \(trimmed)"
        }
    }

    public static func describeDecodingError(_ error: DecodingError) -> (details: String, codingPath: String) {
        switch error {
        case .typeMismatch(let type, let context):
            let path = context.codingPath.map(\.stringValue).joined(separator: ".")
            return ("Tür uyuşmazlığı (\(type)): \(context.debugDescription)", path)
        case .valueNotFound(let type, let context):
            let path = context.codingPath.map(\.stringValue).joined(separator: ".")
            return ("Değer bulunamadı (\(type)): \(context.debugDescription)", path)
        case .keyNotFound(let key, let context):
            let fullPath = (context.codingPath + [key]).map(\.stringValue).joined(separator: ".")
            return ("Anahtar eksik ('\(key.stringValue)'): \(context.debugDescription)", fullPath)
        case .dataCorrupted(let context):
            let path = context.codingPath.map(\.stringValue).joined(separator: ".")
            return ("Bozuk veri: \(context.debugDescription)", path)
        @unknown default:
            return ("Bilinmeyen ayrıştırma hatası: \(error.localizedDescription)", "")
        }
    }
}
