//
//  DocumentReaderView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 21.11.2026.
//

import PDFKit
import SwiftData
import SwiftUI

struct DocumentReaderView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Bindable var document: ReaderDocument

    @State private var content: Content = .loading
    @State private var speech = ReaderSpeechController()
    @State private var pageRequest: Int?
    @State private var visibleTextRange = NSRange(location: 0, length: 0)
    @State private var showGoToPage = false
    @State private var goToPageText = ""
    @State private var speechMessage: String?
    @AppStorage("readerTextFontSize") private var fontSize: Double = 18
    @AppStorage("readerVoiceTipDismissed") private var voiceTipDismissed = false

    private enum Content {
        case loading
        case pdf(PDFDocument)
        case text(String)
        case failed
    }

    var body: some View {
        reader
            .navigationTitle(document.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.hidden, for: .tabBar)
            .toolbar { toolbarContent }
            .safeAreaInset(edge: .bottom) { bottomBar }
            .task { await load() }
            .onAppear { document.lastOpenedAt = .now }
            .onDisappear {
                speech.stop()
                try? modelContext.save()
            }
            .onChange(of: scenePhase) { _, phase in
                if phase != .active { try? modelContext.save() }
            }
            .alert("Sayfaya Git", isPresented: $showGoToPage) {
                TextField("Sayfa (1–\(document.totalUnits))", text: $goToPageText)
                    .keyboardType(.numberPad)
                Button("İptal", role: .cancel) {}
                Button("Git") {
                    if let page = Int(goToPageText) { pageRequest = page - 1 }
                }
            }
            .alert("Sesli Okuma", isPresented: speechMessageBinding) {
                Button("Tamam", role: .cancel) {}
            } message: {
                Text(speechMessage ?? "")
            }
    }

    // MARK: - Reader

    @ViewBuilder
    private var reader: some View {
        switch content {
        case .loading:
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed:
            KitaplarimEmptyStateView(
                title: "Dosya açılamadı",
                systemImage: "exclamationmark.triangle",
                description: "Dosya silinmiş, taşınmış ya da bozuk olabilir. Dosyalar uygulamasında Kitaplarım › Dosyalarım klasörünü kontrol et."
            )
        case .pdf(let pdf):
            PDFReaderView(
                pdf: pdf,
                initialPage: document.position,
                pageRequest: $pageRequest,
                highlight: speech.isActive ? speech.highlight.map { PDFHighlight(page: speech.currentUnit, range: $0) } : nil,
                onPageChange: { page in
                    guard page != document.position || document.totalUnits != pdf.pageCount else { return }
                    // A page turned by hand (not by the voice) restarts speech at that page's top.
                    if !speech.isActive { document.speechOffset = 0 }
                    document.updatePosition(page, total: pdf.pageCount)
                    try? modelContext.save()
                }
            )
        case .text(let text):
            TextReaderView(
                text: text,
                fontSize: fontSize,
                initialOffset: document.position,
                highlight: speech.isActive ? speech.highlight : nil,
                onScroll: { visible, atEnd in
                    visibleTextRange = visible
                    let total = (text as NSString).length
                    document.updatePosition(atEnd ? total - 1 : visible.location, total: total)
                    try? modelContext.save()
                }
            )
        }
    }

    /// Loads the PDF or decodes the text file off the main thread, recording its size in units.
    private func load() async {
        let url = document.fileURL
        switch document.format {
        case .pdf:
            guard let pdf = PDFDocument(url: url), pdf.pageCount > 0 else {
                content = .failed
                return
            }
            if document.totalUnits != pdf.pageCount {
                document.updatePosition(document.position, total: pdf.pageCount)
            }
            content = .pdf(pdf)
        case .text:
            let text = await Task.detached(priority: .userInitiated) {
                (try? Data(contentsOf: url)).map(TextFileDecoder.decode)
            }.value
            guard let text else {
                content = .failed
                return
            }
            document.totalUnits = (text as NSString).length
            content = .text(text)
        }
    }

    // MARK: - Toolbar & bottom bar

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        if case .text = content {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        fontSize = min(fontSize + 2, 32)
                    } label: {
                        Label("Yazıyı Büyüt", systemImage: "textformat.size.larger")
                    }
                    .disabled(fontSize >= 32)
                    Button {
                        fontSize = max(fontSize - 2, 12)
                    } label: {
                        Label("Yazıyı Küçült", systemImage: "textformat.size.smaller")
                    }
                    .disabled(fontSize <= 12)
                } label: {
                    Image(systemName: "textformat.size")
                        .foregroundStyle(AppColors.primary)
                }
                .accessibilityLabel("Yazı boyutu")
            }
        }
        ToolbarItem(placement: .topBarTrailing) {
            Button(action: toggleSpeech) {
                Image(systemName: speech.isActive ? "speaker.wave.2.fill" : "speaker.wave.2")
                    .foregroundStyle(AppColors.primary)
            }
            .accessibilityLabel(speech.isActive ? "Sesli okumayı kapat" : "Sesli oku")
            .disabled(!isLoaded)
        }
    }

    @ViewBuilder
    private var bottomBar: some View {
        if isLoaded {
            VStack(spacing: AppSpacing.sm) {
                if speech.isActive, speech.hasOnlyBasicVoice, !voiceTipDismissed {
                    voiceTip
                }
                if speech.isActive {
                    ReaderSpeechControlsBar(speech: speech) { speech.stop() }
                }
                progressBar
            }
            .padding(.horizontal, AppSpacing.screenHorizontal)
            .padding(.bottom, AppSpacing.xs)
        }
    }

    private var progressBar: some View {
        HStack(spacing: AppSpacing.md) {
            ProgressView(value: document.progress)
                .tint(AppColors.primary)
            Text(progressText)
                .font(AppTypography.captionBold)
                .monospacedDigit()
                .foregroundStyle(AppColors.textSecondary)
            if document.format == .pdf {
                Button {
                    goToPageText = ""
                    showGoToPage = true
                } label: {
                    Image(systemName: "arrow.right.doc.on.clipboard")
                }
                .accessibilityLabel("Sayfaya git")
            }
        }
        .padding(.horizontal, AppSpacing.md)
        .padding(.vertical, 10)
        .glassEffect(.regular, in: .capsule)
    }

    private var voiceTip: some View {
        HStack(alignment: .top, spacing: AppSpacing.sm) {
            Image(systemName: "waveform")
                .foregroundStyle(AppColors.primary)
            Text("Daha doğal bir ses için: Ayarlar › Erişilebilirlik › Sesli İçerik › Sesler › Türkçe bölümünden \"Gelişmiş\" bir ses indirebilirsin.")
                .font(AppTypography.caption)
                .foregroundStyle(AppColors.textSecondary)
            Button {
                voiceTipDismissed = true
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(AppColors.textTertiary)
            }
            .accessibilityLabel("İpucunu kapat")
        }
        .padding(AppSpacing.md)
        .glassEffect(.regular, in: .rect(cornerRadius: 16))
    }

    /// Percentage, plus the page position for PDFs.
    private var progressText: String {
        let percent = DocumentFormatting.percent(document.progress)
        guard let position = DocumentFormatting.position(of: document) else { return percent }
        return "\(percent) · \(position)"
    }

    private var isLoaded: Bool {
        switch content {
        case .pdf, .text: true
        case .loading, .failed: false
        }
    }

    // MARK: - Speech

    /// Stops speech, or starts it from the saved spot (text: from the visible area if that spot is off screen).
    private func toggleSpeech() {
        if speech.isActive {
            speech.stop()
            return
        }
        // Saved per sentence so the spot survives the app being killed while listening in the background.
        speech.onProgress = { _, offset in
            document.speechOffset = offset
            try? modelContext.save()
        }
        switch content {
        case .pdf(let pdf):
            speech.onUnitChange = { page in pageRequest = page }
            let source = SpeechSource(
                title: document.title,
                unitCount: pdf.pageCount,
                artwork: DocumentThumbnailProvider.shared.cachedThumbnail(for: document.id),
                text: { pdf.page(at: $0)?.string ?? "" }
            )
            if !speech.start(source, unit: document.position, offset: document.speechOffset) {
                speechMessage = "Bu sayfadan itibaren okunabilir metin bulunamadı. PDF taranmış (yalnızca görüntü) olabilir; şimdilik sesli okuma metin içeren PDF'lerde çalışıyor."
            }
        case .text(let text):
            speech.onUnitChange = nil
            let source = SpeechSource(title: document.title, unitCount: 1, artwork: nil, text: { _ in text })
            // Resume where the voice stopped if that spot is on screen; otherwise read from what is visible.
            let visible = NSRange(location: visibleTextRange.location, length: visibleTextRange.length + 1)
            let offset = NSLocationInRange(document.speechOffset, visible) ? document.speechOffset : visibleTextRange.location
            if !speech.start(source, unit: 0, offset: offset) {
                speechMessage = "Bu dosyada okunabilir metin bulunamadı."
            }
        case .loading, .failed:
            break
        }
    }

    private var speechMessageBinding: Binding<Bool> {
        Binding(get: { speechMessage != nil }, set: { if !$0 { speechMessage = nil } })
    }
}
