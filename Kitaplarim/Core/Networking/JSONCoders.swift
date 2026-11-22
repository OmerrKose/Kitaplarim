//
//  JSONCoders.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 22.11.2026.
//

import Foundation

nonisolated enum JSONCoders {
    static let iso8601Encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }()

    static let iso8601Decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()
}
