//
//  ReadingSessionLiveActivity.swift
//  KitaplarimWidgetExtension
//
//  Created by Ömer Köse on 10.09.2026.
//

#if os(iOS)
import SwiftUI
import WidgetKit
import ActivityKit
import AppIntents

@available(iOS 16.1, *)
struct ReadingSessionLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ReadingSessionActivityAttributes.self) { context in
            // ─── Lock Screen / Banner UI ─────────────────────────
            VStack(spacing: 12) {
                // Top Row: Book Info (Left) + Prominent Timer (Flush Right)
                HStack(alignment: .center, spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Color.indigo.opacity(0.22))
                            .frame(width: 46, height: 46)

                        Image(systemName: context.state.isPaused ? "pause.fill" : "book.pages.fill")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(Color.indigo)
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        Text(context.attributes.bookTitle)
                            .font(.headline.bold())
                            .lineLimit(1)
                            .foregroundStyle(.white)

                        Text(context.attributes.bookAuthor)
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.75))
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    // Prominent Timer (No redundant status text, flush right)
                    VStack(alignment: .trailing, spacing: 0) {
                        if context.state.isPaused {
                            HStack(spacing: 5) {
                                Circle()
                                    .fill(Color.orange)
                                    .frame(width: 7, height: 7)
                                Text(formatDuration(context.state.currentElapsedSeconds))
                                    .font(.system(size: 26, weight: .bold, design: .rounded))
                                    .monospacedDigit()
                                    .multilineTextAlignment(.trailing)
                                    .foregroundStyle(.white.opacity(0.85))
                            }
                        } else {
                            Text(context.attributes.sessionStartDate, style: .timer)
                                .font(.system(size: 26, weight: .bold, design: .rounded))
                                .monospacedDigit()
                                .multilineTextAlignment(.trailing)
                                .foregroundStyle(.white)
                        }
                    }
                    .fixedSize(horizontal: true, vertical: false)
                }
                .frame(maxWidth: .infinity)

                // Prominent Large Progress Bar (8pt)
                if context.attributes.totalPages > 0 {
                    let ratio = min(1.0, max(0.0, Double(context.state.currentPage) / Double(context.attributes.totalPages)))
                    VStack(spacing: 5) {
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(Color.white.opacity(0.18))
                                Capsule()
                                    .fill(
                                        LinearGradient(colors: [Color.indigo, Color.purple], startPoint: .leading, endPoint: .trailing)
                                    )
                                    .frame(width: max(8, geo.size.width * CGFloat(ratio)))
                            }
                        }
                        .frame(height: 8)

                        HStack {
                            Text("s. \(context.state.currentPage) / \(context.attributes.totalPages)")
                                .font(.system(size: 11, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.85))
                            Spacer()
                            Text("%\(Int(ratio * 100)) tamamlandı")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundStyle(Color.indigo)
                        }
                    }
                    .padding(.top, 2)
                }

                // Interactive Pill Buttons (42pt height Capsule)
                HStack(spacing: 12) {
                    Button(intent: ToggleReadingSessionLiveActivityIntent()) {
                        HStack(spacing: 6) {
                            Image(systemName: context.state.isPaused ? "play.fill" : "pause.fill")
                                .font(.system(size: 13, weight: .bold))
                            Text(context.state.isPaused ? "Devam Et" : "Duraklat")
                                .font(.system(size: 13, weight: .bold))
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 42)
                        .background(Color.white.opacity(0.18))
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)

                    Button(intent: EndReadingSessionLiveActivityIntent()) {
                        HStack(spacing: 6) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 13, weight: .bold))
                            Text("Bitir")
                                .font(.system(size: 13, weight: .bold))
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 42)
                        .background(Color.green.opacity(0.28))
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 2)
            }
            .padding(16)
            .activityBackgroundTint(Color.black.opacity(0.92))
            .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                // ─── Expanded Island UI ─────────────────────────────
                DynamicIslandExpandedRegion(.leading) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(Color.indigo.opacity(0.22))
                            .frame(width: 32, height: 32)

                        Image(systemName: context.state.isPaused ? "pause.fill" : "book.pages.fill")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Color.indigo)
                    }
                }

                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing, spacing: 0) {
                        if context.state.isPaused {
                            HStack(spacing: 4) {
                                Circle()
                                    .fill(Color.orange)
                                    .frame(width: 6, height: 6)
                                Text(formatDuration(context.state.currentElapsedSeconds))
                                    .font(.system(size: 22, weight: .bold, design: .rounded))
                                    .monospacedDigit()
                                    .multilineTextAlignment(.trailing)
                                    .foregroundStyle(.white.opacity(0.85))
                            }
                        } else {
                            Text(context.attributes.sessionStartDate, style: .timer)
                                .font(.system(size: 22, weight: .bold, design: .rounded))
                                .monospacedDigit()
                                .multilineTextAlignment(.trailing)
                                .foregroundStyle(.white)
                        }
                    }
                    .fixedSize(horizontal: true, vertical: false)
                }

                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 8) {
                        // Full-width Title & Author (Zero truncation)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(context.attributes.bookTitle)
                                .font(.headline.bold())
                                .lineLimit(1)
                                .foregroundStyle(.white)

                            Text(context.attributes.bookAuthor)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }

                        if context.attributes.totalPages > 0 {
                            let ratio = min(1.0, max(0.0, Double(context.state.currentPage) / Double(context.attributes.totalPages)))
                            VStack(spacing: 3) {
                                GeometryReader { geo in
                                    ZStack(alignment: .leading) {
                                        Capsule().fill(Color.white.opacity(0.2))
                                        Capsule().fill(Color.indigo).frame(width: max(6, geo.size.width * CGFloat(ratio)))
                                    }
                                }
                                .frame(height: 7)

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

                        HStack(spacing: 12) {
                            Button(intent: ToggleReadingSessionLiveActivityIntent()) {
                                HStack(spacing: 4) {
                                    Image(systemName: context.state.isPaused ? "play.fill" : "pause.fill")
                                    Text(context.state.isPaused ? "Devam" : "Duraklat")
                                }
                                .font(.caption.bold())
                                .frame(maxWidth: .infinity)
                                .frame(height: 34)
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
                                .font(.caption.bold())
                                .frame(maxWidth: .infinity)
                                .frame(height: 34)
                                .background(Color.green.opacity(0.28))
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
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Color.indigo)
            } compactTrailing: {
                if context.state.isPaused {
                    Text(formatDuration(context.state.currentElapsedSeconds))
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .multilineTextAlignment(.trailing)
                        .foregroundStyle(.orange)
                        .fixedSize(horizontal: true, vertical: false)
                } else {
                    Text(context.attributes.sessionStartDate, style: .timer)
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .multilineTextAlignment(.trailing)
                        .foregroundStyle(.white)
                        .frame(maxWidth: 48, alignment: .trailing)
                }
            } minimal: {
                Image(systemName: "book.pages.fill")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Color.indigo)
            }
        }
    }

    private func formatDuration(_ duration: TimeInterval) -> String {
        let totalSeconds = Int(duration)
        let hours = totalSeconds / 3600
        let mins = (totalSeconds % 3600) / 60
        let secs = totalSeconds % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, mins, secs)
        } else {
            return String(format: "%02d:%02d", mins, secs)
        }
    }
}
#endif
