//
//  PDFReaderView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 21.11.2026.
//

import PDFKit
import SwiftUI

struct PDFHighlight: Equatable {
    let page: Int
    /// Word being read aloud, as a range in `PDFPage.string`.
    let range: NSRange
}

struct PDFReaderView: UIViewRepresentable {
    let pdf: PDFDocument
    let initialPage: Int
    /// Set to move to a page (scrubber, "Sayfaya git", speech turning pages); cleared once applied.
    @Binding var pageRequest: Int?
    let highlight: PDFHighlight?
    var onPageChange: (Int) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onPageChange: onPageChange)
    }

    func makeUIView(context: Context) -> PDFView {
        let view = FittedPDFView()
        view.document = pdf
        view.displayMode = .singlePageContinuous
        view.displayDirection = .vertical
        view.usePageViewController(false)
        view.autoScales = true
        view.backgroundColor = UIColor(AppColors.background)
        context.coordinator.attach(to: view, initialPage: initialPage)
        return view
    }

    func updateUIView(_ view: PDFView, context: Context) {
        context.coordinator.onPageChange = onPageChange
        if let pageRequest {
            context.coordinator.go(toPage: pageRequest, in: view)
            DispatchQueue.main.async { self.pageRequest = nil }
        }
        context.coordinator.apply(highlight, in: view)
    }

    static func dismantleUIView(_ view: PDFView, coordinator: Coordinator) {
        NotificationCenter.default.removeObserver(coordinator)
    }

    final class Coordinator: NSObject {
        var onPageChange: (Int) -> Void
        /// Page-change notifications fired by the initial layout (always page 0) must not overwrite the saved position.
        private var isRestoring = true
        private var lastHighlight: PDFHighlight?

        init(onPageChange: @escaping (Int) -> Void) {
            self.onPageChange = onPageChange
        }

        /// Observes page changes and jumps to `initialPage` once the view has laid out.
        func attach(to view: PDFView, initialPage: Int) {
            NotificationCenter.default.addObserver(self, selector: #selector(pageChanged(_:)), name: .PDFViewPageChanged, object: view)
            DispatchQueue.main.async { [weak self, weak view] in
                guard let self, let view else { return }
                self.go(toPage: initialPage, in: view)
                self.isRestoring = false
                self.reportCurrentPage(of: view)
            }
        }

        /// Shows page `index` (clamped), unless it is already the current page.
        func go(toPage index: Int, in view: PDFView) {
            guard let document = view.document, document.pageCount > 0 else { return }
            let clamped = min(max(index, 0), document.pageCount - 1)
            guard let page = document.page(at: clamped), page != view.currentPage else { return }
            view.go(to: page)
        }

        /// Highlights the spoken word and scrolls to it when it leaves the visible area.
        func apply(_ highlight: PDFHighlight?, in view: PDFView) {
            guard highlight != lastHighlight else { return }
            lastHighlight = highlight
            guard let highlight,
                  let page = view.document?.page(at: highlight.page),
                  let selection = page.selection(for: highlight.range) else {
                view.highlightedSelections = nil
                return
            }
            selection.color = UIColor.systemYellow.withAlphaComponent(0.45)
            view.highlightedSelections = [selection]

            // Follow the voice, but only scroll when the word leaves the visible area.
            let bounds = selection.bounds(for: page)
            let visible = view.bounds.insetBy(dx: 0, dy: 80)
            if !visible.contains(view.convert(bounds, from: page)) {
                view.go(to: bounds.insetBy(dx: 0, dy: -120), on: page)
            }
        }

        @objc private func pageChanged(_ notification: Notification) {
            guard !isRestoring, let view = notification.object as? PDFView else { return }
            reportCurrentPage(of: view)
        }

        /// Reports the index of the page currently shown.
        private func reportCurrentPage(of view: PDFView) {
            guard let page = view.currentPage, let index = view.document?.index(for: page) else { return }
            onPageChange(index)
        }
    }
}

/// PDFView subclass that keeps `minScaleFactor` aligned with `scaleFactorForSizeToFit` on layout/rotation,
/// preventing pinch-out below screen width while preserving any active zoom-in.
private final class FittedPDFView: PDFView {
    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.width > 0, bounds.height > 0, document != nil else { return }
        let fit = scaleFactorForSizeToFit
        guard fit > 0 else { return }
        if abs(minScaleFactor - fit) > 0.001 {
            minScaleFactor = fit
            maxScaleFactor = fit * 5
        }
        if scaleFactor < minScaleFactor {
            scaleFactor = minScaleFactor
        }
    }
}
