//
//  TextRecognitionService.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.02.2026.
//

import UIKit
import Vision

actor TextRecognitionService {
    static let shared = TextRecognitionService()

    enum RecognitionError: LocalizedError {
        case invalidImage
        case visionError(String)
        case noTextFound

        var errorDescription: String? {
            switch self {
            case .invalidImage:
                return "Görüntü işlenemedi."
            case .visionError(let details):
                return "Metin tanıma hatası: \(details)"
            case .noTextFound:
                return "Görüntüde herhangi bir metin bulunamadı."
            }
        }
    }

    /// Recognizes text from a given UIImage using Apple Vision VNRecognizeTextRequest
    func recognizeText(from image: UIImage) async throws -> String {
        guard let cgImage = image.cgImage else {
            throw RecognitionError.invalidImage
        }

        return try await withCheckedThrowingContinuation { continuation in
            let request = VNRecognizeTextRequest { request, error in
                if let error = error {
                    continuation.resume(throwing: RecognitionError.visionError(error.localizedDescription))
                    return
                }

                guard let observations = request.results as? [VNRecognizedTextObservation] else {
                    continuation.resume(throwing: RecognitionError.noTextFound)
                    return
                }

                let recognizedStrings = observations.compactMap { observation in
                    observation.topCandidates(1).first?.string
                }

                let fullText = recognizedStrings.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)

                if fullText.isEmpty {
                    continuation.resume(throwing: RecognitionError.noTextFound)
                } else {
                    continuation.resume(returning: fullText)
                }
            }

            // High accuracy and language recognition configuration
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            request.recognitionLanguages = ["tr-TR", "en-US"]

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(throwing: RecognitionError.visionError(error.localizedDescription))
            }
        }
    }
}
