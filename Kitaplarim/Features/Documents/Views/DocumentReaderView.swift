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
    @State private var pdfDisplayMode: PDFDisplayMode = .page
    @AppStorage("readerTextFontSize") private var fontSize: Double = 18

    private enum PDFDisplayMode {
        case page
        case transcript
    }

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
            .safeAreaInset(edge: .bottom) {
                if isLoaded {
                    DocumentReaderBottomBar(document: document, speech: speech) {
                        goToPageText = ""
                        showGoToPage = true
                    }
                }
            }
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
            .messageAlert("Sesli Okuma", message: $speechMessage)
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
            if pdfDisplayMode == .transcript {
                DocumentTranscriptView(
                    pdf: pdf,
                    initialPage: document.position,
                    pageRequest: $pageRequest,
                    fontSize: fontSize,
                    activeUnit: speech.isActive ? speech.currentUnit : nil,
                    activeHighlight: speech.isActive ? speech.highlight : nil,
                    onPageChange: { page in
                        guard page != document.position || document.totalUnits != pdf.pageCount else { return }
                        if !speech.isActive { document.speechOffset = 0 }
                        document.updatePosition(page, total: pdf.pageCount)
                        try? modelContext.save()
                    },
                    onTapSentence: { page, offset in
                        startPDFSpeech(pdf: pdf, page: page, offset: offset, normalized: true)
                    }
                )
            } else {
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
            }
        case .text(let text):
            TextReaderView(
                text: text,
                fontSize: fontSize,
                initialOffset: document.position,
                highlight: speech.isActive ? speech.highlight : nil,
                onScroll: { visible, atEnd in
                    visibleTextRange = visible
                    let total = document.totalUnits
                    document.updatePosition(atEnd ? total - 1 : visible.location, total: total)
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

    // MARK: - Toolbar

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        if case .pdf = content {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    if speech.isActive { speech.stop() }
                    pdfDisplayMode = pdfDisplayMode == .page ? .transcript : .page
                } label: {
                    Image(systemName: pdfDisplayMode == .page ? "doc.plaintext" : "doc.richtext")
                        .foregroundStyle(AppColors.primary)
                }
                .accessibilityLabel(pdfDisplayMode == .page ? "Metin görünümüne geç" : "Sayfa görünümüne geç")
            }
        }
        if showsFontSizeControl {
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

    private var isLoaded: Bool {
        switch content {
        case .pdf, .text: true
        case .loading, .failed: false
        }
    }

    private var showsFontSizeControl: Bool {
        switch content {
        case .text: return true
        case .pdf: return pdfDisplayMode == .transcript
        case .loading, .failed: return false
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
            startPDFSpeech(pdf: pdf, page: document.position, offset: document.speechOffset, normalized: pdfDisplayMode == .transcript)
        case .text(let text):
            speech.onUnitChange = nil
            startSpeech(
                .text(text, title: document.title),
                unit: 0,
                offset: SpeechSource.resumeOffset(saved: document.speechOffset, visible: visibleTextRange),
                failureMessage: "Bu dosyada okunabilir metin bulunamadı."
            )
        case .loading, .failed:
            break
        }
    }

    private func startPDFSpeech(pdf: PDFDocument, page: Int, offset: Int, normalized: Bool) {
        speech.onProgress = { _, progressOffset in
            document.speechOffset = progressOffset
            try? modelContext.save()
        }
        speech.onUnitChange = { newPage in
            pageRequest = newPage
            document.updatePosition(newPage, total: pdf.pageCount)
            try? modelContext.save()
        }
        let artwork = DocumentThumbnailProvider.shared.cachedThumbnail(for: document.id)
        startSpeech(
            .pdf(pdf, title: document.title, artwork: artwork, normalized: normalized),
            unit: page,
            offset: offset,
            failureMessage: "Bu sayfadan itibaren okunabilir metin bulunamadı. PDF taranmış (yalnızca görüntü) olabilir; şimdilik sesli okuma metin içeren PDF'lerde çalışıyor."
        )
    }

    private func startSpeech(_ source: SpeechSource, unit: Int, offset: Int, failureMessage: String) {
        Task {
            if await !speech.start(source, unit: unit, offset: offset) {
                speechMessage = failureMessage
            }
        }
    }
}
