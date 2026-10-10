//
//  AppError.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.08.2026.
//

import Foundation

/// Unified error type for all app-level errors.
enum AppError: LocalizedError {
    case invalidURL
    case requestFailed
    case decodingFailed(underlying: Error?)
    case httpError(Int)
    case networkUnavailable
    case timedOut
    case allProvidersFailed
    case bookNotFound
    case cameraPermissionDenied
    
    var errorDescription: String? {
        switch self {
        case .invalidURL:           return "Geçersiz URL."
        case .requestFailed:        return "İstek başarısız."
        case .decodingFailed:       return "Veri çözümlenemedi."
        case .httpError(let code):
            switch code {
            case 403: return "Kitap arama servisi erişim kotası veya engeli (HTTP 403). Lütfen manuel arama deneyin."
            case 429: return "Çok fazla istek gönderildi, biraz bekleyin (HTTP 429)."
            case 500...599: return "Sunucu hatası (HTTP \(code)). Lütfen tekrar deneyin."
            default: return "HTTP Hata \(code). Lütfen tekrar deneyin."
            }
        case .networkUnavailable:   return "İnternet bağlantısı yok."
        case .timedOut:             return "Bağlantı zaman aşımına uğradı."
        case .allProvidersFailed:   return "Hiçbir kitap kaynağına ulaşılamadı. Lütfen internet bağlantınızı kontrol edin."
        case .bookNotFound:         return "Kitap bulunamadı."
        case .cameraPermissionDenied: return "Kamera erişimine izin verilmedi."
        }
    }
}

typealias APIError = AppError
