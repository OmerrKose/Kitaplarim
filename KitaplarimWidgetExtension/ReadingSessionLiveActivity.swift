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
    private let accentBurgundy = Color(red: 0.788, green: 0.447, blue: 0.486) // #C9727C high-contrast on dark banner

    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ReadingSessionActivityAttributes.self) { context in
            // ─── Lock Screen / Notification Banner UI ─────────────────
            VStack(alignment: .leading, spacing: 10) {
                // Top Row: Cover / Icon (Left) + Book Info (Center) + Live Timer (Right)
                HStack(alignment: .center, spacing: 12) {
                    coverOrBadgeView(context: context, width: 38, height: 54)

                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 5) {
                            Circle()
                                .fill(context.state.isPaused ? Color.orange : Color.green)
                                .frame(width: 6, height: 6)
                            Text(context.state.isPaused ? "DURAKLATILDI" : "OKUMA SEANSI")
                                .font(.system(size: 9, weight: .bold))
                                .tracking(0.6)
                                .foregroundStyle(context.state.isPaused ? Color.orange : accentBurgundy)
                        }

                        Text(context.attributes.bookTitle)
                            .font(.system(.subheadline, design: .serif).weight(.bold))
                            .lineLimit(1)
                            .foregroundStyle(.white)

                        if !context.attributes.bookAuthor.isEmpty {
                            Text(context.attributes.bookAuthor)
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.75))
                                .lineLimit(1)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    timerView(context: context, fontSize: 21, width: 78)
                }

                // Progress Bar
                if context.attributes.totalPages > 0 {
                    let ratio = min(1.0, max(0.0, Double(context.state.currentPage) / Double(context.attributes.totalPages)))
                    VStack(spacing: 4) {
                        ProgressView(value: ratio)
                            .progressViewStyle(.linear)
                            .tint(accentBurgundy)

                        HStack {
                            Text("Sayfa \(context.state.currentPage) / \(context.attributes.totalPages)")
                                .font(.system(size: 11, weight: .semibold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(.white.opacity(0.85))
                            Spacer()
                            Text("%\(Int(ratio * 100)) tamamlandı")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(accentBurgundy)
                        }
                    }
                }

                // Interactive Action Buttons (Pause/Resume, +10 sf, Finish)
                HStack(spacing: 8) {
                    Button(intent: ToggleReadingSessionLiveActivityIntent()) {
                        HStack(spacing: 5) {
                            Image(systemName: context.state.isPaused ? "play.fill" : "pause.fill")
                                .font(.system(size: 11, weight: .bold))
                            Text(context.state.isPaused ? "Devam Et" : "Duraklat")
                                .font(.system(size: 12, weight: .bold))
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 36)
                        .background(Color.white.opacity(0.16))
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)

                    Button(intent: IncrementLiveActivityPageIntent(delta: 10)) {
                        HStack(spacing: 3) {
                            Image(systemName: "plus")
                                .font(.system(size: 10, weight: .bold))
                            Text("10 sf")
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 14)
                        .frame(height: 36)
                        .background(accentBurgundy.opacity(0.32))
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)

                    Button(intent: EndReadingSessionLiveActivityIntent()) {
                        HStack(spacing: 5) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 11, weight: .bold))
                            Text("Bitir")
                                .font(.system(size: 12, weight: .bold))
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 36)
                        .background(Color.green.opacity(0.28))
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(14)
            .activityBackgroundTint(Color(red: 0.10, green: 0.09, blue: 0.08).opacity(0.94))
            .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                // ─── Expanded Island UI (Left/Right of camera cutout kept compact; Title & Controls in Bottom) ───
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 6) {
                        coverOrBadgeView(context: context, width: 24, height: 34)
                        Text(context.state.isPaused ? "Duraklatıldı" : "Okunuyor")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(context.state.isPaused ? .orange : accentBurgundy)
                            .lineLimit(1)
                    }
                    .padding(.leading, 2)
                }

                DynamicIslandExpandedRegion(.trailing) {
                    timerView(context: context, fontSize: 16, width: 66)
                        .padding(.trailing, 2)
                }

                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(context.attributes.bookTitle)
                                .font(.system(.subheadline, design: .serif).weight(.bold))
                                .lineLimit(1)
                                .foregroundStyle(.white)
                            Spacer(minLength: 8)
                            if context.attributes.totalPages > 0 {
                                Text("s. \(context.state.currentPage)/\(context.attributes.totalPages)")
                                    .font(.caption2.weight(.bold))
                                    .monospacedDigit()
                                    .foregroundStyle(.white.opacity(0.8))
                            }
                        }

                        if context.attributes.totalPages > 0 {
                            let ratio = min(1.0, max(0.0, Double(context.state.currentPage) / Double(context.attributes.totalPages)))
                            ProgressView(value: ratio)
                                .progressViewStyle(.linear)
                                .tint(accentBurgundy)
                        }

                        HStack(spacing: 8) {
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

                            Button(intent: IncrementLiveActivityPageIntent(delta: 10)) {
                                Text("+10 sf")
                                    .font(.caption2.bold())
                                    .padding(.horizontal, 12)
                                    .frame(height: 30)
                                    .background(accentBurgundy.opacity(0.35))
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
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(context.state.isPaused ? .orange : accentBurgundy)
            } compactTrailing: {
                if context.state.isPaused {
                    Text(formatDuration(context.state.currentElapsedSeconds))
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.orange)
                } else {
                    Text(context.state.timerReferenceDate, style: .timer)
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .multilineTextAlignment(.trailing)
                        .frame(width: 46, alignment: .trailing)
                        .foregroundStyle(.white)
                }
            } minimal: {
                Image(systemName: context.state.isPaused ? "pause.fill" : "book.pages.fill")
                    .font(.caption2)
                    .foregroundStyle(context.state.isPaused ? .orange : accentBurgundy)
            }
        }
    }

    // MARK: - Cover or Fallback Badge
    @ViewBuilder
    private func coverOrBadgeView(
        context: ActivityViewContext<ReadingSessionActivityAttributes>,
        width: CGFloat,
        height: CGFloat
    ) -> some View {
        let coverImage: UIImage? = {
            guard let filename = context.attributes.coverFilename,
                  let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.com.omerkose.Kitaplarim") else {
                return nil
            }
            let url = container.appendingPathComponent("WidgetCovers", isDirectory: true).appendingPathComponent(filename)
            return UIImage(contentsOfFile: url.path)
        }()

        if let uiImage = coverImage {
            Image(uiImage: uiImage)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: width, height: height)
                .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
        } else {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(accentBurgundy.opacity(0.24))
                    .frame(width: height * 0.78, height: height * 0.78)

                Image(systemName: context.state.isPaused ? "pause.fill" : "book.pages.fill")
                    .font(.system(size: height * 0.36, weight: .semibold))
                    .foregroundStyle(accentBurgundy)
            }
        }
    }

    // MARK: - Reusable Timer View (Lock Screen + Expanded Island)
    @ViewBuilder
    private func timerView(
        context: ActivityViewContext<ReadingSessionActivityAttributes>,
        fontSize: CGFloat,
        width: CGFloat
    ) -> some View {
        if context.state.isPaused {
            Text(formatDuration(context.state.currentElapsedSeconds))
                .font(.system(size: fontSize, weight: .bold, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .foregroundStyle(.orange)
                .frame(minWidth: width, alignment: .trailing)
        } else {
            Text(context.state.timerReferenceDate, style: .timer)
                .font(.system(size: fontSize, weight: .bold, design: .rounded))
                .monospacedDigit()
                .multilineTextAlignment(.trailing)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .foregroundStyle(.white)
                .frame(width: width, alignment: .trailing)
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
