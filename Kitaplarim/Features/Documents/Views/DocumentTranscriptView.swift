//
//  DocumentTranscriptView.swift
//  Kitaplarim
//
//  Flowing normalized text transcript for PDF documents with tap-to-read sentence selection.
//

import PDFKit
import SwiftUI

struct DocumentTranscriptView: View {
    let pdf: PDFDocument
    let initialPage: Int
    @Binding var pageRequest: Int?
    let fontSize: Double
    let activeUnit: Int?
    let activeHighlight: NSRange?
    var onPageChange: (Int) -> Void
    var onTapSentence: (_ page: Int, _ offset: Int) -> Void

    @State private var pageChunks: [Int: [SpeechChunk]] = [:]
    @State private var loadedPages: Set<Int> = []
    @State private var didInitialScroll = false

    private struct ChunkID: Hashable {
        let page: Int
        let offset: Int
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: AppSpacing.lg) {
                    ForEach(0..<pdf.pageCount, id: \.self) { page in
                        pageSection(for: page)
                            .id("page-\(page)")
                            .onAppear {
                                ensureLoaded(page: page)
                                if didInitialScroll, activeUnit == nil {
                                    onPageChange(page)
                                }
                            }
                    }
                }
                .padding(.horizontal, AppSpacing.screenHorizontal)
                .padding(.top, AppSpacing.md)
                .padding(.bottom, 120)
            }
            .paperBackground()
            .onAppear {
                ensureLoaded(page: initialPage)
                if !didInitialScroll {
                    didInitialScroll = true
                    if initialPage > 0 {
                        proxy.scrollTo("page-\(initialPage)", anchor: .top)
                    }
                }
            }
            .onChange(of: pageRequest) { _, requested in
                guard let requested else { return }
                let clamped = min(max(requested, 0), max(pdf.pageCount - 1, 0))
                ensureLoaded(page: clamped)
                withAnimation(AppAnimation.easeOut) {
                    proxy.scrollTo("page-\(clamped)", anchor: .top)
                }
                pageRequest = nil
            }
            .onChange(of: activeChunkID) { _, id in
                guard let id else { return }
                withAnimation(AppAnimation.easeOut) {
                    proxy.scrollTo(id, anchor: .center)
                }
            }
        }
    }

    private var activeChunkID: ChunkID? {
        guard let activeUnit, let activeHighlight,
              let chunks = pageChunks[activeUnit],
              let active = chunks.first(where: { NSIntersectionRange($0.range, activeHighlight).length > 0 }) else {
            return nil
        }
        return ChunkID(page: activeUnit, offset: active.range.location)
    }

    @ViewBuilder
    private func pageSection(for page: Int) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            Text("Sayfa \(page + 1)")
                .font(AppTypography.captionBold)
                .foregroundStyle(AppColors.textTertiary)
                .padding(.bottom, 2)

            let chunks = pageChunks[page] ?? []
            if loadedPages.contains(page) && chunks.isEmpty {
                Text("Bu sayfada okunabilir metin katmanı bulunamadı.")
                    .font(AppTypography.footnote)
                    .foregroundStyle(AppColors.textTertiary)
                    .italic()
            } else {
                ForEach(chunks, id: \.range.location) { chunk in
                    let isActive = activeUnit == page
                        && activeHighlight.map { NSIntersectionRange(chunk.range, $0).length > 0 } == true
                    Button {
                        onTapSentence(page, chunk.range.location)
                    } label: {
                        Text(chunk.text)
                            .font(AppTypography.literata(.semiBold, size: fontSize))
                            .lineSpacing(6)
                            .foregroundStyle(AppColors.textPrimary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, isActive ? 8 : 0)
                            .padding(.vertical, isActive ? 4 : 2)
                            .background(
                                RoundedRectangle(cornerRadius: AppRadius.sm, style: .continuous)
                                    .fill(isActive ? AppColors.primary.opacity(0.14) : Color.clear)
                            )
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .id(ChunkID(page: page, offset: chunk.range.location))
                    .accessibilityHint("Buradan sesli okumayı başlat")
                }
            }
        }
    }

    private func ensureLoaded(page: Int) {
        guard page >= 0, page < pdf.pageCount, !loadedPages.contains(page) else { return }
        loadedPages.insert(page)
        let raw = pdf.page(at: page)?.string ?? ""
        let normalized = SpeechSegmenter.normalizePDFText(raw)
        pageChunks[page] = SpeechSegmenter.chunks(in: normalized)
    }
}
