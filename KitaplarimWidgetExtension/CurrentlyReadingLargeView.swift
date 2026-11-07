//
//  CurrentlyReadingLargeView.swift
//  KitaplarimWidgetExtension
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI
import WidgetKit

public struct CurrentlyReadingLargeView: View {
    let entry: CurrentlyReadingEntry
    let book: CurrentlyReadingWidgetData

    public init(entry: CurrentlyReadingEntry, book: CurrentlyReadingWidgetData) {
        self.entry = entry
        self.book = book
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Hero active book inside an elevated surface card
            HStack(alignment: .center, spacing: 14) {
                WidgetCoverThumbnailView(book: book, width: 78, height: 116)

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        HStack(spacing: 4) {
                            Circle()
                                .fill(Color.green)
                                .frame(width: 6, height: 6)
                            Text("ŞU AN OKUNUYOR")
                                .font(.system(size: 9, weight: .bold))
                                .tracking(0.8)
                                .foregroundStyle(WidgetPalette.accent)
                        }
                        Spacer()
                        Text("%\(book.progressPercentage)")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(WidgetPalette.accent)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(WidgetPalette.accentSoft)
                            .clipShape(Capsule())
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text(book.title)
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .lineLimit(2)
                            .foregroundStyle(.primary)

                        Text(book.author)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 0)

                    VStack(spacing: 4) {
                        WidgetProgressBar(progress: book.progress, height: 6)

                        HStack {
                            Text("s. \(book.currentPage)/\(book.totalPages)")
                                .font(.system(size: 10, weight: .semibold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                            Spacer()
                            if book.totalPages > book.currentPage {
                                Text("\(book.totalPages - book.currentPage) sayfa kaldı")
                                    .font(.system(size: 10, weight: .medium, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(.tertiary)
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: 116, alignment: .leading)
            }
            .padding(12)
            .background(WidgetPalette.surface)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(WidgetPalette.border, lineWidth: 0.75)
            )

            if !entry.additionalBooks.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("DİĞER OKUNANLAR")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(0.8)
                        .foregroundStyle(.secondary)

                    ForEach(entry.additionalBooks) { other in
                        Link(destination: URL(string: "kitaplarim://book/\(other.id.uuidString)")!) {
                            HStack(spacing: 10) {
                                WidgetCoverThumbnailView(book: other, width: 28, height: 42)
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack {
                                        Text(other.title)
                                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                                            .lineLimit(1)
                                            .foregroundStyle(.primary)
                                        Spacer()
                                        Text("%\(other.progressPercentage)")
                                            .font(.system(size: 11, weight: .bold, design: .rounded))
                                            .monospacedDigit()
                                            .foregroundStyle(WidgetPalette.accent)
                                    }
                                    Text("\(other.author) • s. \(other.currentPage)/\(other.totalPages)")
                                        .font(.system(size: 11, weight: .medium))
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                            }
                            .padding(10)
                            .background(WidgetPalette.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(WidgetPalette.border, lineWidth: 0.75)
                            )
                        }
                    }
                }
            } else {
                Spacer(minLength: 0)
                VStack(alignment: .leading, spacing: 8) {
                    Text("\(String(entry.goal.targetYear)) OKUMA ÖZETİ")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(0.8)
                        .foregroundStyle(.secondary)

                    HStack(spacing: 10) {
                        goalSummaryPill(icon: "book.closed.fill", title: "Yıllık Hedef", value: "\(entry.goal.readCount)/\(entry.goal.goalCount)")
                        goalSummaryPill(icon: "doc.text.fill", title: "Sayfa", value: "\(entry.goal.totalPagesRead)")
                        goalSummaryPill(icon: "flame.fill", title: "Seri", value: "\(entry.goal.streakDays) gün")
                    }
                }
            }

            Spacer(minLength: 0)
        }
        .padding(15)
        .containerBackground(for: .widget) {
            WidgetPalette.paperBackground
        }
    }

    private func goalSummaryPill(icon: String, title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.caption2)
                    .foregroundStyle(WidgetPalette.accent)
                Text(title)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Text(value)
                .font(.system(.subheadline, design: .rounded).weight(.bold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .foregroundStyle(.primary)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(WidgetPalette.surface)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(WidgetPalette.border, lineWidth: 0.75)
        )
    }
}
