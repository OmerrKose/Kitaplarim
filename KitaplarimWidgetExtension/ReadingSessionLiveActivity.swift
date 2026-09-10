//
//  ReadingSessionLiveActivity.swift
//  KitaplarimWidgetExtension
//
//  Created by Ömer Köse on 10.09.2026.
//

#if canImport(ActivityKit)
import SwiftUI
import WidgetKit
import ActivityKit
@available(iOS 16.1, *)
struct ReadingSessionLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ReadingSessionActivityAttributes.self) { context in
            // ─── Lock Screen / Banner UI ─────────────────────────
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color.indigo.opacity(0.16))
                        .frame(width: 44, height: 44)

                    Image(systemName: context.state.isPaused ? "pause.fill" : "book.pages.fill")
                        .font(.title3)
                        .foregroundStyle(Color.indigo)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(context.attributes.bookTitle)
                        .font(.subheadline.bold())
                        .lineLimit(1)
                        .foregroundStyle(.primary)

                    HStack(spacing: 6) {
                        Text(context.attributes.bookAuthor)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)

                        if context.attributes.totalPages > 0 {
                            Text("• s. \(context.state.currentPage)/\(context.attributes.totalPages)")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    if context.state.isPaused {
                        Text(formatDuration(context.state.currentElapsedSeconds))
                            .font(.system(.title3, design: .rounded).bold())
                            .monospacedDigit()
                            .foregroundStyle(.secondary)

                        Text("Duraklatıldı")
                            .font(.caption2.bold())
                            .foregroundStyle(.orange)
                    } else {
                        Text(timerInterval: context.attributes.sessionStartDate...Date.distantFuture, countsDown: false)
                            .font(.system(.title3, design: .rounded).bold())
                            .monospacedDigit()
                            .foregroundStyle(Color.indigo)

                        Text("Okunuyor")
                            .font(.caption2.bold())
                            .foregroundStyle(.green)
                    }
                }
            }
            .padding(14)
            .activityBackgroundTint(Color.black.opacity(0.85))
            .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                // ─── Expanded Island UI ─────────────────────────────
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 8) {
                        Image(systemName: "book.pages.fill")
                            .font(.title3)
                            .foregroundStyle(Color.indigo)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(context.attributes.bookTitle)
                                .font(.subheadline.bold())
                                .lineLimit(1)
                            Text(context.attributes.bookAuthor)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                }

                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing, spacing: 2) {
                        if context.state.isPaused {
                            Text(formatDuration(context.state.currentElapsedSeconds))
                                .font(.system(.subheadline, design: .rounded).bold())
                                .foregroundStyle(.secondary)
                            Text("Duraklatıldı")
                                .font(.caption2)
                                .foregroundStyle(.orange)
                        } else {
                            Text(timerInterval: context.attributes.sessionStartDate...Date.distantFuture, countsDown: false)
                                .font(.system(.subheadline, design: .rounded).bold())
                                .foregroundStyle(Color.indigo)
                            Text("Okunuyor")
                                .font(.caption2)
                                .foregroundStyle(.green)
                        }
                    }
                }

                DynamicIslandExpandedRegion(.bottom) {
                    if context.attributes.totalPages > 0 {
                        let ratio = min(1.0, Double(context.state.currentPage) / Double(context.attributes.totalPages))
                        HStack(spacing: 8) {
                            ProgressView(value: ratio)
                                .tint(Color.indigo)

                            Text("\(context.state.currentPage)/\(context.attributes.totalPages) sf")
                                .font(.caption2.bold())
                                .foregroundStyle(.secondary)
                        }
                        .padding(.top, 4)
                    }
                }
            } compactLeading: {
                Image(systemName: context.state.isPaused ? "pause.fill" : "book.pages.fill")
                    .font(.caption2)
                    .foregroundStyle(Color.indigo)
            } compactTrailing: {
                if context.state.isPaused {
                    Text(formatDuration(context.state.currentElapsedSeconds))
                        .font(.system(.caption2, design: .rounded).bold())
                        .monospacedDigit()
                        .foregroundStyle(.orange)
                } else {
                    Text(timerInterval: context.attributes.sessionStartDate...Date.distantFuture, countsDown: false)
                        .font(.system(.caption2, design: .rounded).bold())
                        .monospacedDigit()
                        .foregroundStyle(Color.indigo)
                }
            } minimal: {
                Image(systemName: "book.pages.fill")
                    .font(.caption2)
                    .foregroundStyle(Color.indigo)
            }
        }
    }

    private func formatDuration(_ duration: TimeInterval) -> String {
        let mins = Int(duration) / 60
        let secs = Int(duration) % 60
        return String(format: "%02d:%02d", mins, secs)
    }
}
#endif
