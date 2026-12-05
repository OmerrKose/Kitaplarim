//
//  ReadingSessionSummaryView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 25.10.2026.
//

import SwiftUI

struct ReadingSessionSummaryView: View {
    let book: Book
    let startPage: Int
    let endPage: Int
    let elapsedTime: TimeInterval
    let onDismiss: () -> Void

    /// Motivational title, subtitle, icon and color chosen by pages read and completion.
    private var motivationData: (title: String, subtitle: String, icon: String, color: Color) {
        let pages = max(0, endPage - startPage)
        let total = book.pageCount ?? 0

        if total > 0 && endPage >= total {
            return ("Kitabı Bitirdin! 🏆", "Tebrikler! Bu harika eseri tamamladın. Kütüphanene yeni bir başarı ekledin.", "sparkles", .yellow)
        } else if pages == 0 {
            return ("Kısa Bir Mola! ☕", "Okumaya zaman ayırmak bile güzel bir alışkanlıktır. Bir dahaki sefere daha odaklı devam edebilirsin!", "cup.and.saucer.fill", AppColors.brass)
        } else if pages <= 10 {
            return ("Güzel Bir Başlangıç! 🌱", "Her sayfa hedefine giden bir adımdır. Yarın hedefini biraz daha artırmayı deneyebilirsin!", "leaf.fill", .green)
        } else if pages <= 30 {
            return ("Verimli Bir Seans! 📚", "Harika bir odaklanma ve tempo yakaladın! Böyle devam et.", "book.closed.fill", .indigo)
        } else {
            return ("Efsanevi İlerleme! 🚀🔥", "Müthiş bir okuma yaptın! Bugünün okuma rekorlarına bir yenisini ekledin.", "flame.fill", .red)
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Spacer()

                let feedback = motivationData

                ZStack {
                    Circle()
                        .fill(feedback.color.opacity(0.14))
                        .frame(width: 88, height: 88)
                    Image(systemName: feedback.icon)
                        .font(.system(size: 40, weight: .bold))
                        .foregroundStyle(feedback.color)
                }

                VStack(spacing: 8) {
                    Text(feedback.title)
                        .font(.title2.bold())
                        .multilineTextAlignment(.center)

                    Text(feedback.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                }

                let pagesRead = max(0, endPage - startPage)
                let mins = Int(elapsedTime / 60)

                VStack(spacing: 14) {
                    HStack {
                        Label("Toplam Süre", systemImage: "clock")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(mins) dk \(Int(elapsedTime) % 60) sn").bold()
                    }
                    Divider()
                    HStack {
                        Label("Okunan Sayfa", systemImage: "book.pages")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(pagesRead) sayfa").bold().foregroundStyle(AppColors.accent)
                    }
                    if pagesRead > 0 && mins > 0 {
                        Divider()
                        HStack {
                            Label("Okuma Hızı", systemImage: "bolt.fill")
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text("\(String(format: "%.1f", Double(mins) / Double(pagesRead))) dk / sayfa").bold().foregroundStyle(AppColors.statusRead)
                        }
                    }
                }
                .padding(18)
                .background(AppColors.secondarySurface)
                .clipShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
                .padding(.horizontal, 20)

                Spacer()

                Button {
                    onDismiss()
                } label: {
                    Text("Tamamla")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .frame(height: 54)
                }
                .buttonStyle(.borderedProminent)
                .tint(AppColors.primaryFill)
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
            .paperBackground()
            .navigationTitle("Seans Özeti")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
