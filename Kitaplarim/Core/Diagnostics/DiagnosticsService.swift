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
}

struct StoredDiagnosticReport: Identifiable, Sendable {
    let report: DiagnosticReport
    let fileURL: URL

    var id: String { report.id }
}

// MARK: - Diagnostics Service

final class DiagnosticsService: NSObject, MXMetricManagerSubscriber, @unchecked Sendable {
    static let shared = DiagnosticsService()

    private let fileManager = FileManager.default
    private let queue = DispatchQueue(label: "com.omerkose.Kitaplarim.diagnostics", qos: .utility)

    private let diagnosticsDirectory: URL?
    private static let maxKeptReports = 20

    private override init() {
        let fileManager = FileManager.default
        let dir = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first?
            .appendingPathComponent("Diagnostics", isDirectory: true)
        if let dir {
            try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        diagnosticsDirectory = dir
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

        let formatter = AppDateFormatters.iso8601Filename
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
        for old in fileManager.files(in: dir, extensions: ["json"]).dropFirst(Self.maxKeptReports) {
            try? fileManager.removeItem(at: old.url)
        }
    }

    // MARK: - Query & Management

    /// Decodes every stored report, newest first, paired with the file it was read from.
    func loadReports() -> [StoredDiagnosticReport] {
        guard let dir = diagnosticsDirectory else { return [] }
        return fileManager.files(in: dir, extensions: ["json"])
            .compactMap { file in
                guard let data = try? Data(contentsOf: file.url),
                      let report = try? JSONCoders.iso8601Decoder.decode(DiagnosticReport.self, from: data) else { return nil }
                return StoredDiagnosticReport(report: report, fileURL: file.url)
            }
            .sorted { $0.report.timestamp > $1.report.timestamp }
    }

    func deleteReport(_ stored: StoredDiagnosticReport) {
        try? fileManager.removeItem(at: stored.fileURL)
    }

    func clearAllReports() {
        guard let dir = diagnosticsDirectory else { return }
        let urls = (try? fileManager.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)) ?? []
        for url in urls where url.pathExtension == "json" {
            try? fileManager.removeItem(at: url)
        }
    }
}
