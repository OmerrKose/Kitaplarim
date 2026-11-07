//
//  CurrentlyReadingProvider.swift
//  KitaplarimWidgetExtension
//
//  Created by Ömer Köse on 07.11.2026.
//

import WidgetKit

public struct CurrentlyReadingEntry: TimelineEntry {
    public let date: Date
    public let book: CurrentlyReadingWidgetData?
    public let additionalBooks: [CurrentlyReadingWidgetData]
    public let goal: ReadingGoalWidgetData

    public init(
        date: Date,
        book: CurrentlyReadingWidgetData?,
        additionalBooks: [CurrentlyReadingWidgetData] = [],
        goal: ReadingGoalWidgetData = .placeholder
    ) {
        self.date = date
        self.book = book
        self.additionalBooks = additionalBooks
        self.goal = goal
    }
}

public struct CurrentlyReadingProvider: TimelineProvider {
    public init() {}

    public func placeholder(in context: Context) -> CurrentlyReadingEntry {
        CurrentlyReadingEntry(date: Date(), book: .placeholder, additionalBooks: [], goal: .placeholder)
    }

    public func getSnapshot(in context: Context, completion: @escaping (CurrentlyReadingEntry) -> Void) {
        if context.isPreview {
            completion(CurrentlyReadingEntry(date: Date(), book: .placeholder, additionalBooks: [], goal: .placeholder))
            return
        }
        let payload = WidgetDataSyncService.shared.loadPayload()
        let first = payload.currentlyReading.first
        let others = Array(payload.currentlyReading.dropFirst().prefix(2))
        completion(CurrentlyReadingEntry(date: Date(), book: first, additionalBooks: others, goal: payload.goal))
    }

    public func getTimeline(in context: Context, completion: @escaping (Timeline<CurrentlyReadingEntry>) -> Void) {
        let payload = WidgetDataSyncService.shared.loadPayload()
        let first = payload.currentlyReading.first
        let others = Array(payload.currentlyReading.dropFirst().prefix(2))
        let entry = CurrentlyReadingEntry(date: Date(), book: first, additionalBooks: others, goal: payload.goal)
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date()
        let timeline = Timeline(entries: [entry], policy: .after(nextUpdate))
        completion(timeline)
    }
}
