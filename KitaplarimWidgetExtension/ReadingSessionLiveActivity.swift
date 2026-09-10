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
import AppIntents

@available(iOS 16.1, *)
struct ReadingSessionLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ReadingSessionActivityAttributes.self) { context in
            // ─── Lock Screen / Banner UI ─────────────────────────
            VStack(spacing: 10) {
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(Color.indigo.opacity(0.18))
                            .frame(width: 42, height: 42)

                        Image(systemName: context.state.isPaused ? "pause.fill" : "book.pages.fill")
                            .font(.title3)
                            .foregroundStyle(Color.indigo)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text(context.attributes.bookTitle)
                            .font(.subheadline.bold())
                            .lineLimit(1)
                            .foregroundStyle(.white)

                        Text(context.attributes.bookAuthor)
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.75))
                            .lineLimit(1)
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 2) {
                        if context.state.isPaused {
                            Text(formatDuration(context.state.currentElapsedSeconds))
                                .font(.system(.title3, design: .rounded).bold())
                                .monospacedDigit()
                                .foregroundStyle(.white.opacity(0.7))

                            Text("Duraklatıldı")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(.orange)
                        } else {
                            Text(timerInterval: context.attributes.sessionStartDate...Date.distantFuture, countsDown: false)
                                .font(.system(.title3, design: .rounded).bold())
                                .monospacedDigit()
                                .foregroundStyle(Color.indigo)

                            Text("Okunuyor")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(.green)
                        }
                    }
                }

                // Prominent Progress Bar
                if context.attributes.totalPages > 0 {
                    let ratio = min(1.0, max(0.0, Double(context.state.currentPage) / Double(context.attributes.totalPages)))
                    VStack(spacing: 4) {
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(Color.white.opacity(0.18))
                                Capsule()
                                    .fill(
                                        LinearGradient(colors: [Color.indigo, Color.purple], startPoint: .leading, endPoint: .trailing)
                                    )
                                    .frame(width: max(6, geo.size.width * CGFloat(ratio)))
                            }
                        }
                        .frame(height: 7)

                        HStack {
                            Text("s. \(context.state.currentPage) / \(context.attributes.totalPages)")
                                .font(.system(size: 10, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.8))
                            Spacer()
                            Text("%\(Int(ratio * 100)) tamamlandı")
                                .font(.system(size: 10, weight: .bold, design: .rounded))
                                .foregroundStyle(Color.indigo)
                        }
                    }
                    .padding(.top, 2)
                }

                // Interactive Control Buttons
                HStack(spacing: 10) {
                    Button(intent: ToggleReadingSessionLiveActivityIntent()) {
                        HStack(spacing: 5) {
                            Image(systemName: context.state.isPaused ? "play.fill" : "pause.fill")
                                .font(.system(size: 11, weight: .bold))
                            Text(context.state.isPaused ? "Devam Et" : "Duraklat")
                                .font(.system(size: 12, weight: .semibold))
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 36)
                        .background(Color.white.opacity(0.16))
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    Button(intent: EndReadingSessionLiveActivityIntent()) {
                        HStack(spacing: 5) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 11, weight: .bold))
                            Text("Bitir")
                                .font(.system(size: 12, weight: .semibold))
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 36)
                        .background(Color.green.opacity(0.25))
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 2)
            }
            .padding(14)
            .activityBackgroundTint(Color.black.opacity(0.88))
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
                    VStack(spacing: 6) {
                        if context.attributes.totalPages > 0 {
                            let ratio = min(1.0, max(0.0, Double(context.state.currentPage) / Double(context.attributes.totalPages)))
                            VStack(spacing: 2) {
                                GeometryReader { geo in
                                    ZStack(alignment: .leading) {
                                        Capsule().fill(Color.white.opacity(0.2))
                                        Capsule().fill(Color.indigo).frame(width: max(6, geo.size.width * CGFloat(ratio)))
                                    }
                                }
                                .frame(height: 6)

                                HStack {
                                    Text("\(context.state.currentPage)/\(context.attributes.totalPages) sf")
                                        .font(.caption2.bold())
                                        .foregroundStyle(.secondary)
                                    Spacer()
                                    Text("%\(Int(ratio * 100))")
                                        .font(.caption2.bold())
                                        .foregroundStyle(Color.indigo)
                                }
                            }
                        }

                        HStack(spacing: 10) {
                            Button(intent: ToggleReadingSessionLiveActivityIntent()) {
                                HStack(spacing: 4) {
                                    Image(systemName: context.state.isPaused ? "play.fill" : "pause.fill")
                                    Text(context.state.isPaused ? "Devam" : "Duraklat")
                                }
                                .font(.caption2.bold())
                                .frame(maxWidth: .infinity)
                                .frame(height: 30)
                                .background(Color.white.opacity(0.18))
                                .foregroundStyle(.white)
                                .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)

                            Button(intent: EndReadingSessionLiveActivityIntent()) {
                                HStack(spacing: 4) {
                                    Image(systemName: "checkmark.circle.fill")
                                    Text("Bitir")
                                }
                                .font(.caption2.bold())
                                .frame(maxWidth: .infinity)
                                .frame(height: 30)
                                .background(Color.green.opacity(0.25))
                                .foregroundStyle(.white)
                                .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.top, 4)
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
