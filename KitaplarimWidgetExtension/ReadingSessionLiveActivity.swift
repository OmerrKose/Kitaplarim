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
            VStack(spacing: 10) {
                // Top Row: Book Info (Left) + Prominent Timer (Flush Right)
                HStack(alignment: .center, spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Color.indigo.opacity(0.22))
                            .frame(width: 44, height: 44)

                        Image(systemName: context.state.isPaused ? "pause.fill" : "book.pages.fill")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(Color.indigo)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text(context.attributes.bookTitle)
                            .font(.headline.bold())
                            .lineLimit(1)
                            .foregroundStyle(.white)

                        Text(context.attributes.bookAuthor)
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.75))
                            .lineLimit(1)
                    }
                    .layoutPriority(0)

                    Spacer(minLength: 12)

                    // Prominent Timer (Flush Right)
                    timerView(context: context, fontSize: 24)
                }
                .frame(maxWidth: .infinity)

                // Progress Bar
                if context.attributes.totalPages > 0 {
                    let ratio = min(1.0, max(0.0, Double(context.state.currentPage) / Double(context.attributes.totalPages)))
                    VStack(spacing: 3) {
                        ProgressView(value: ratio)
                            .progressViewStyle(.linear)
                            .tint(Color.indigo)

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
                }

                // Interactive Pill Buttons
                HStack(spacing: 12) {
                    Button(intent: ToggleReadingSessionLiveActivityIntent()) {
                        HStack(spacing: 6) {
                            Image(systemName: context.state.isPaused ? "play.fill" : "pause.fill")
                                .font(.system(size: 12, weight: .bold))
                            Text(context.state.isPaused ? "Devam Et" : "Duraklat")
                                .font(.system(size: 13, weight: .bold))
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 38)
                        .background(Color.white.opacity(0.18))
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)

                    Button(intent: EndReadingSessionLiveActivityIntent()) {
                        HStack(spacing: 6) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 12, weight: .bold))
                            Text("Bitir")
                                .font(.system(size: 13, weight: .bold))
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 38)
                        .background(Color.green.opacity(0.28))
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(14)
            .activityBackgroundTint(Color.black.opacity(0.88))
            .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                // ─── Expanded Island UI ─────────────────────────────
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 8) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(Color.indigo.opacity(0.22))
                                .frame(width: 32, height: 32)

                            Image(systemName: context.state.isPaused ? "pause.fill" : "book.pages.fill")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(Color.indigo)
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            Text(context.attributes.bookTitle)
                                .font(.subheadline.bold())
                                .lineLimit(1)
                                .foregroundStyle(.white)
                            Text(context.attributes.bookAuthor)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                }

                DynamicIslandExpandedRegion(.trailing) {
                    timerView(context: context, fontSize: 18)
                }

                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 6) {
                        if context.attributes.totalPages > 0 {
                            let ratio = min(1.0, max(0.0, Double(context.state.currentPage) / Double(context.attributes.totalPages)))
                            VStack(spacing: 2) {
                                ProgressView(value: ratio)
                                    .progressViewStyle(.linear)
                                    .tint(Color.indigo)

                                HStack {
                                    Text("s. \(context.state.currentPage)/\(context.attributes.totalPages)")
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
                                .frame(height: 28)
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
                                .frame(height: 28)
                                .background(Color.green.opacity(0.25))
                                .foregroundStyle(.white)
                                .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.top, 2)
                }
            } compactLeading: {
                Image(systemName: context.state.isPaused ? "pause.fill" : "book.pages.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.indigo)
            } compactTrailing: {
                // Same opacity(0) overlay to prevent Text(timerInterval:) from
                // inflating the Dynamic Island pill width
                if context.state.isPaused {
                    Text(formatDuration(context.state.currentElapsedSeconds))
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.orange)
                } else {
                    let timerEnd = context.attributes.sessionStartDate.addingTimeInterval(86400)
                    Text(formatDuration(context.state.currentElapsedSeconds))
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .opacity(0)
                        .overlay(alignment: .trailing) {
                            Text(timerInterval: context.attributes.sessionStartDate...timerEnd, countsDown: false)
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .monospacedDigit()
                                .multilineTextAlignment(.trailing)
                                .foregroundStyle(.white)
                        }
                }
            } minimal: {
                Image(systemName: "book.pages.fill")
                    .font(.caption2)
                    .foregroundStyle(Color.indigo)
            }
        }
    }

    // MARK: - Reusable Timer View (Lock Screen + Expanded Island)

    @ViewBuilder
    private func timerView(
        context: ActivityViewContext<ReadingSessionActivityAttributes>,
        fontSize: CGFloat
    ) -> some View {
        if context.state.isPaused {
            HStack(spacing: 4) {
                Circle()
                    .fill(Color.orange)
                    .frame(width: fontSize > 20 ? 7 : 6, height: fontSize > 20 ? 7 : 6)
                Text(formatDuration(context.state.currentElapsedSeconds))
                    .font(.system(size: fontSize, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.orange)
            }
        } else {
            let timerEnd = context.attributes.sessionStartDate.addingTimeInterval(86400)
            // Use opacity(0) instead of hidden() — WidgetKit strips hidden() views
            // from the render tree entirely, but opacity(0) keeps layout intact
            Text(formatDuration(context.state.currentElapsedSeconds))
                .font(.system(size: fontSize, weight: .bold, design: .rounded))
                .monospacedDigit()
                .opacity(0)
                .overlay(alignment: .trailing) {
                    Text(timerInterval: context.attributes.sessionStartDate...timerEnd, countsDown: false)
                        .font(.system(size: fontSize, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .multilineTextAlignment(.trailing)
                        .foregroundStyle(.white)
                }
        }
    }

    // MARK: - Duration Formatter

    private func formatDuration(_ duration: TimeInterval) -> String {
        let totalSeconds = Int(max(0, duration))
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
