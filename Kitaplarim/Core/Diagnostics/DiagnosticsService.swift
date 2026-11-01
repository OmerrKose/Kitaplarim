//
//  DiagnosticsService.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 02.11.2026.
//

import Foundation
import MetricKit
import UIKit

// MARK: - Diagnostic Report Model

struct DiagnosticReport: Codable, Identifiable, Sendable {
    let id: String
    let timestamp: Date
    let type: String
    let summary: String
    let details: [String: String]
    let appVersion: String
    let osVersion: String

    var shareableText: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .medium
        formatter.locale = Locale(identifier: "tr_TR")

        var lines = [
            "=== Tanılama Raporu ===",
            "Tür: \(type)",
            "Tarih: \(formatter.string(from: timestamp))",
            "Uygulama Sürümü: \(appVersion)",
            "İşletim Sistemi: \(osVersion)",
            "Özet: \(summary)"
        ]

        if !details.isEmpty {
            lines.append("Detaylar:")
            for (key, value) in details.sorted(by: { $0.key < $1.key }) {
                lines.append("  • \(key): \(value)")
            }
        }
        lines.append("=======================")
        return lines.joined(separator: "\n")
    }
}

// MARK: - Diagnostics Service

final class DiagnosticsService: NSObject, MXMetricManagerSubscriber, @unchecked Sendable {
    static let shared = DiagnosticsService()

    private let fileManager = FileManager.default
    private let queue = DispatchQueue(label: "com.omerkose.Kitaplarim.diagnostics", qos: .utility)

    private var diagnosticsDirectory: URL? {
        guard let documents = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first else {
            return nil
        }
        let dir = documents.appendingPathComponent("Diagnostics", isDirectory: true)
        if !fileManager.fileExists(atPath: dir.path) {
            try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    private override init() {
        super.init()
    }

    // MARK: - Lifecycle & Registration

    func start() {
        MXMetricManager.shared.add(self)
        AppLog.diagnostics.info("DiagnosticsService registered as MXMetricManagerSubscriber")
    }

    func stop() {
        MXMetricManager.shared.remove(self)
    }

    // MARK: - MXMetricManagerSubscriber

    func didReceive(_ payloads: [MXMetricPayload]) {
        AppLog.diagnostics.debug("Received \(payloads.count) metric payloads")
    }

    func didReceive(_ payloads: [MXDiagnosticPayload]) {
        queue.async { [weak self] in
            self?.processDiagnosticPayloads(payloads)
        }
    }

    // MARK: - Payload Processing

    private func processDiagnosticPayloads(_ payloads: [MXDiagnosticPayload]) {
        for payload in payloads {
            let eventDate = payload.timeStampEnd

            if let crashDiagnostics = payload.crashDiagnostics {
                for crash in crashDiagnostics {
                    var summaryParts: [String] = []
                    if let term = crash.terminationReason { summaryParts.append("Neden: \(term)") }
                    if let sig = crash.signal { summaryParts.append("Signal: \(sig)") }
                    if let code = crash.exceptionCode { summaryParts.append("Kod: \(code)") }

                    var details: [String: String] = [:]
                    if let term = crash.terminationReason { details["terminationReason"] = term }
                    if let sig = crash.signal { details["signal"] = "\(sig)" }
                    if let type = crash.exceptionType { details["exceptionType"] = "\(type)" }
                    if let code = crash.exceptionCode { details["exceptionCode"] = "\(code)" }
                    if let vm = crash.virtualMemoryRegionInfo { details["virtualMemoryRegionInfo"] = vm }

                    saveReport(
                        type: "Çökme (Crash)",
                        summary: summaryParts.isEmpty ? "Uygulama Çökmesi" : summaryParts.joined(separator: ", "),
                        details: details,
                        date: eventDate
                    )
                }
            }

            if let hangDiagnostics = payload.hangDiagnostics {
                for hang in hangDiagnostics {
                    let seconds = hang.hangDuration.converted(to: .seconds).value
                    let summary = String(format: "Takılma Süresi: %.2f sn", seconds)
                    saveReport(
                        type: "Takılma (Hang)",
                        summary: summary,
                        details: ["hangDurationSeconds": String(format: "%.3f", seconds)],
                        date: eventDate
                    )
                }
            }

            if let cpuDiagnostics = payload.cpuExceptionDiagnostics {
                for cpu in cpuDiagnostics {
                    let cpuSec = cpu.totalCPUTime.converted(to: .seconds).value
                    let sampleSec = cpu.totalSampledTime.converted(to: .seconds).value
                    let summary = String(format: "CPU Süresi: %.2f sn / %.2f sn", cpuSec, sampleSec)
                    saveReport(
                        type: "CPU Aşımı",
                        summary: summary,
                        details: [
                            "totalCPUTimeSeconds": String(format: "%.3f", cpuSec),
                            "totalSampledTimeSeconds": String(format: "%.3f", sampleSec)
                        ],
                        date: eventDate
                    )
                }
            }

            if let diskDiagnostics = payload.diskWriteExceptionDiagnostics {
                for disk in diskDiagnostics {
                    let mb = disk.totalWritesCaused.converted(to: .megabytes).value
                    let summary = String(format: "Disk Yazımı: %.1f MB", mb)
                    saveReport(
                        type: "Disk Yazma Aşımı",
                        summary: summary,
                        details: ["totalWritesCausedMB": String(format: "%.2f", mb)],
                        date: eventDate
                    )
                }
            }
        }
    }

    // MARK: - Save & Prune

    func recordReport(
        type: String,
        summary: String,
        details: [String: String] = [:],
        date: Date = Date()
    ) {
        queue.async { [weak self] in
            self?.saveReport(type: type, summary: summary, details: details, date: date)
        }
    }

    private func saveReport(
        type: String,
        summary: String,
        details: [String: String],
        date: Date
    ) {
        guard let dir = diagnosticsDirectory else { return }

        let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let buildNumber = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        let osVersion = UIDevice.current.systemVersion

        let id = UUID().uuidString
        let report = DiagnosticReport(
            id: id,
            timestamp: date,
            type: type,
            summary: summary,
            details: details,
            appVersion: "\(appVersion) (\(buildNumber))",
            osVersion: "iOS \(osVersion)"
        )

        AppLog.diagnostics.error("MetricKit tanılama kaydedildi: [\(type, privacy: .public)] \(summary, privacy: .public)")

        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withYear, .withMonth, .withDay, .withTime]
        let dateTag = formatter.string(from: date).replacingOccurrences(of: ":", with: "-")
        let fileURL = dir.appendingPathComponent("diag_\(dateTag)_\(id.prefix(8)).json")

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601

        do {
            let data = try encoder.encode(report)
            try data.write(to: fileURL, options: .atomic)
            pruneOldReports()
        } catch {
            AppLog.diagnostics.error("Tanılama raporu kaydedilemedi: \(error.localizedDescription)")
        }
    }

    private func pruneOldReports() {
        guard let dir = diagnosticsDirectory else { return }
        do {
            let fileURLs = try fileManager.contentsOfDirectory(
                at: dir,
                includingPropertiesForKeys: [.contentModificationDateKey],
                options: [.skipsHiddenFiles]
            ).filter { $0.pathExtension == "json" }

            guard fileURLs.count > 20 else { return }

            let sorted = try fileURLs.map { url -> (URL, Date) in
                let values = try url.resourceValues(forKeys: [.contentModificationDateKey])
                return (url, values.contentModificationDate ?? Date.distantPast)
            }.sorted { $0.1 > $1.1 } // newest first

            for item in sorted.dropFirst(20) {
                try? fileManager.removeItem(at: item.0)
            }
        } catch {
            AppLog.diagnostics.error("Eski tanılama raporları temizlenemedi: \(error.localizedDescription)")
        }
    }

    // MARK: - Query & Management

    func loadReports() -> [DiagnosticReport] {
        guard let dir = diagnosticsDirectory else { return [] }
        do {
            let fileURLs = try fileManager.contentsOfDirectory(
                at: dir,
                includingPropertiesForKeys: [.contentModificationDateKey],
                options: [.skipsHiddenFiles]
            ).filter { $0.pathExtension == "json" }

            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601

            var reports: [DiagnosticReport] = []
            for url in fileURLs {
                if let data = try? Data(contentsOf: url),
                   let report = try? decoder.decode(DiagnosticReport.self, from: data) {
                    reports.append(report)
                }
            }
            return reports.sorted { $0.timestamp > $1.timestamp }
        } catch {
            AppLog.diagnostics.error("Raporlar okunamadı: \(error.localizedDescription)")
            return []
        }
    }

    func fileURL(for reportId: String) -> URL? {
        guard let dir = diagnosticsDirectory else { return nil }
        let urls = (try? fileManager.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)) ?? []
        return urls.first { $0.lastPathComponent.contains(reportId.prefix(8)) }
    }

    func deleteReport(id: String) {
        guard let fileURL = fileURL(for: id) else { return }
        try? fileManager.removeItem(at: fileURL)
    }

    func clearAllReports() {
        guard let dir = diagnosticsDirectory else { return }
        let urls = (try? fileManager.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)) ?? []
        for url in urls where url.pathExtension == "json" {
            try? fileManager.removeItem(at: url)
        }
    }
}
