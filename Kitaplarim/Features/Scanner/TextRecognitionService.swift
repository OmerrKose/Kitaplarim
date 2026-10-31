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

    /// Convert UIImage.Orientation to CGImagePropertyOrientation for Vision
    private func cgImageOrientation(for uiOrientation: UIImage.Orientation) -> CGImagePropertyOrientation {
        switch uiOrientation {
        case .up: return .up
        case .down: return .down
        case .left: return .left
        case .right: return .right
        case .upMirrored: return .upMirrored
        case .downMirrored: return .downMirrored
        case .leftMirrored: return .leftMirrored
        case .rightMirrored: return .rightMirrored
        @unknown default: return .up
        }
    }

    /// Recognizes text from a given UIImage using Apple Vision VNRecognizeTextRequest with precise orientation & language mapping
    func recognizeText(from image: UIImage) async throws -> String {
        guard let cgImage = image.cgImage else {
            throw RecognitionError.invalidImage
        }

        let orientation = cgImageOrientation(for: image.imageOrientation)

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

                let rawText = recognizedStrings.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)

                // Clean unexpected non-Latin/Cyrillic characters if misread
                let cleanedText = self.sanitizeRecognizedText(rawText)

                if cleanedText.isEmpty {
                    continuation.resume(throwing: RecognitionError.noTextFound)
                } else {
                    continuation.resume(returning: cleanedText)
                }
            }

            // High accuracy and language recognition configuration
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            request.recognitionLanguages = ["tr-TR", "en-US"]

            let handler = VNImageRequestHandler(cgImage: cgImage, orientation: orientation, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(throwing: RecognitionError.visionError(error.localizedDescription))
            }
        }
    }

    /// Removes isolated non-Latin/Cyrillic artifact lines that may occur on low quality or sideways images
    private nonisolated func sanitizeRecognizedText(_ text: String) -> String {
        let lines = text.components(separatedBy: .newlines)
        var sanitizedLines = [String]()

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty else { continue }

            // Filter out lines containing predominantly Cyrillic characters if mistakenly recognized
            let cyrillicCount = trimmed.unicodeScalars.filter { scalar in
                (0x0400...0x04FF).contains(scalar.value)
            }.count

            if cyrillicCount > trimmed.count / 3 {
                continue // Skip line if more than 33% Cyrillic artifacts
            }

            sanitizedLines.append(trimmed)
        }

        return sanitizedLines.joined(separator: "\n")
    }
}
