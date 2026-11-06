//
//  AppLog.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.10.2026.
//
import Foundation
@_exported import os

public nonisolated enum AppLog {
    private static let subsystem = "com.omerkose.Kitaplarim"

    public static let network = Logger(subsystem: subsystem, category: "network")
    public static let sync = Logger(subsystem: subsystem, category: "sync")
    public static let persistence = Logger(subsystem: subsystem, category: "persistence")
    public static let scanner = Logger(subsystem: subsystem, category: "scanner")
    public static let widget = Logger(subsystem: subsystem, category: "widget")
    public static let ui = Logger(subsystem: subsystem, category: "ui")
    public static let diagnostics = Logger(subsystem: subsystem, category: "diagnostics")
    public static let general = Logger(subsystem: subsystem, category: "general")
    public static let notifications = Logger(subsystem: subsystem, category: "notifications")
}
