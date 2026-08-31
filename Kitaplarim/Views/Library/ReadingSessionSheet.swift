//
//  ReadingSessionSheet.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 31.08.2026.
//

import SwiftUI
import SwiftData
import Combine

struct ReadingSessionSheet: View {
    @Bindable var book: Book
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var elapsedTime: TimeInterval = 0
    @State private var timerActive = true
    @State private var startPage: Int = 0
    @State private var endPage: Int = 0
    @State private var isFinished = false
    @State private var showSummary = false

    private let timer = Timer.publish(every: 1.0, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {

                // ─── Book Header ───────────────────────────────────────────
                HStack(spacing: 16) {
                    BookCoverView(
                        book: book,
                        width: 52,
                        height: 76,
                        cornerRadius: 8,
                        shadowRadius: 8
                    )

                    VStack(alignment: .leading, spacing: 4) {
                        Text(book.title)
                            .font(.headline)
                            .lineLimit(2)

                        if !book.authors.isEmpty {
                            Text(book.authors.joined(separator: ", "))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        if let total = book.pageCount {
                            Text("Toplam \(total) sayfa • Şu an \(book.currentPage ?? 0). sayfadasınız")
                                .font(.caption2)
                                .foregroundStyle(.indigo)
                        }
                    }
                    Spacer()
                }
                .padding()
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 16))

                // ─── Timer Display ─────────────────────────────────────────
                VStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .stroke(Color.indigo.opacity(0.15), lineWidth: 10)
                            .frame(width: 200, height: 200)

                        Circle()
                            .trim(from: 0, to: min(1.0, CGFloat(elapsedTime.truncatingRemainder(dividingBy: 3600)) / 3600.0))
                            .stroke(
                                LinearGradient(colors: [.indigo, .purple], startPoint: .topLeading, endPoint: .bottomTrailing),
                                style: StrokeStyle(lineWidth: 10, lineCap: .round)
                            )
                            .rotationEffect(.degrees(-90))
                            .frame(width: 200, height: 200)
                            .animation(.linear(duration: 1.0), value: elapsedTime)

                        VStack(spacing: 4) {
                            Text(formatTimer(elapsedTime))
                                .font(.system(size: 40, weight: .bold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(.primary)

                            Text(timerActive ? "Okunuyor..." : "Duraklatıldı")
                                .font(.caption.bold())
                                .foregroundStyle(timerActive ? .indigo : .secondary)
                        }
                    }
                    .padding(.vertical, 12)

                    // Timer Control Buttons
                    HStack(spacing: 16) {
                        Button {
                            withAnimation {
                                timerActive.toggle()
                                HapticManager.impact(.medium)
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: timerActive ? "pause.fill" : "play.fill")
                                Text(timerActive ? "Duraklat" : "Devam Et")
                            }
                            .font(.subheadline.bold())
                            .padding(.horizontal, 20)
                            .padding(.vertical, 12)
                            .background(Color.indigo.opacity(0.12))
                            .foregroundStyle(.indigo)
                            .clipShape(Capsule())
                        }

                        Button {
                            finishSession()
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "checkmark.circle.fill")
                                Text("Seansı Bitir")
                            }
                            .font(.subheadline.bold())
                            .padding(.horizontal, 20)
                            .padding(.vertical, 12)
                            .background(Color.green.opacity(0.15))
                            .foregroundStyle(.green)
                            .clipShape(Capsule())
                        }
                    }
                }

                // ─── Pages Input During / End of Session ───────────────────
                VStack(spacing: 12) {
                    HStack(spacing: 16) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Başlangıç Sayfası")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text("\(startPage)")
                                .font(.title3.bold())
                                .foregroundStyle(.primary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .background(Color(.secondarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12))

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Bitiş Sayfası")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            HStack {
                                TextField("Sayfa", value: $endPage, format: .number)
                                    .font(.title3.bold())
                                    .keyboardType(.numberPad)
                                    .foregroundStyle(.indigo)

                                Stepper("", value: $endPage, in: startPage...(book.pageCount ?? 9999))
                                    .labelsHidden()
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .background(Color(.secondarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }

                    // Live Stats calculation
                    if endPage > startPage && elapsedTime > 30 {
                        let pagesRead = endPage - startPage
                        let minutes = elapsedTime / 60.0
                        let pace = minutes / Double(pagesRead)

                        HStack {
                            Image(systemName: "bolt.fill")
                                .foregroundStyle(.orange)
                            Text("\(pagesRead) sayfa okundu • Ortalama: \(String(format: "%.1f", pace)) dk/sayfa")
                                .font(.caption.bold())
                                .foregroundStyle(.secondary)
                            Spacer()
                        }
                        .padding(.horizontal, 8)
                    }
                }

                Spacer()

            }
            .padding()
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Okuma Seansı")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Kapat") { dismiss() }
                }
            }
            .onReceive(timer) { _ in
                if timerActive {
                    elapsedTime += 1
                }
            }
            .onAppear {
                startPage = book.currentPage ?? 0
                endPage = startPage
            }
            .sheet(isPresented: $showSummary) {
                sessionSummaryView
            }
            .logViewAppearance("ReadingSessionSheet")
        }
    }

    // MARK: - Finish Action
    private func finishSession() {
        timerActive = false
        HapticManager.notification(.success)

        if endPage > (book.currentPage ?? 0) {
            book.currentPage = endPage
            if book.status == .wantToRead {
                book.status = .reading
            }
            if let total = book.pageCount, endPage >= total {
                book.status = .read
                book.finishedDate = Date()
            }
            try? modelContext.save()
        }

        showSummary = true
    }

    // MARK: - Summary View
    private var sessionSummaryView: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Spacer()

                ZStack {
                    Circle()
                        .fill(Color.green.opacity(0.12))
                        .frame(width: 80, height: 80)
                    Image(systemName: "sparkles")
                        .font(.system(size: 38))
                        .foregroundStyle(.green)
                }

                Text("Harika Bir Seans!")
                    .font(.title.bold())

                let pagesRead = max(0, endPage - startPage)
                let mins = Int(elapsedTime / 60)

                VStack(spacing: 12) {
                    HStack {
                        Text("Toplam Süre")
                        Spacer()
                        Text("\(mins) dakika \(Int(elapsedTime) % 60) saniye").bold()
                    }
                    Divider()
                    HStack {
                        Text("Okunan Sayfa")
                        Spacer()
                        Text("\(pagesRead) sayfa").bold().foregroundStyle(.indigo)
                    }
                    if pagesRead > 0 && mins > 0 {
                        Divider()
                        HStack {
                            Text("Okuma Hızı")
                            Spacer()
                            Text("\(String(format: "%.1f", Double(mins) / Double(pagesRead))) dk / sayfa").bold().foregroundStyle(.orange)
                        }
                    }
                }
                .padding()
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .padding(.horizontal)

                Spacer()

                Button {
                    showSummary = false
                    dismiss()
                } label: {
                    Text("Tamamla")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                }
                .buttonStyle(.borderedProminent)
                .tint(.indigo)
                .padding(.horizontal)
                .padding(.bottom, 20)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Seans Özeti")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: - Helper
    private func formatTimer(_ time: TimeInterval) -> String {
        let hours = Int(time) / 3600
        let minutes = (Int(time) % 3600) / 60
        let seconds = Int(time) % 60

        if hours > 0 {
            return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%02d:%02d", minutes, seconds)
        }
    }
}
