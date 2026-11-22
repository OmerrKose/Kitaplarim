//
//  TextReaderView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 21.11.2026.
//

import SwiftUI
import UIKit

struct TextReaderView: UIViewRepresentable {
    let text: String
    let fontSize: CGFloat
    let initialOffset: Int
    /// Word being read aloud (UTF-16 range in `text`).
    let highlight: NSRange?
    /// First and last visible character offsets, and whether the end of the text is reached.
    var onScroll: (_ visible: NSRange, _ atEnd: Bool) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onScroll: onScroll)
    }

    func makeUIView(context: Context) -> ReaderTextView {
        // UITextView because SwiftUI Text is too slow for whole books. TextKit 1 on purpose: with non-contiguous
        // layout it maps scroll offsets <-> character offsets cheaply and supports temporary highlight attributes.
        let view = ReaderTextView(usingTextLayoutManager: false)
        view.isEditable = false
        view.isSelectable = true
        view.backgroundColor = .clear
        view.textContainerInset = UIEdgeInsets(top: 20, left: 18, bottom: 48, right: 18)
        view.layoutManager.allowsNonContiguousLayout = true
        view.delegate = context.coordinator
        view.attributedText = Self.attributed(text, fontSize: fontSize)
        context.coordinator.fontSize = fontSize
        let coordinator = context.coordinator
        view.onFirstLayout = { [weak view] in
            guard let view else { return }
            coordinator.scroll(view, toCharacter: initialOffset)
            coordinator.report(view)
        }
        return view
    }

    func updateUIView(_ view: ReaderTextView, context: Context) {
        let coordinator = context.coordinator
        coordinator.onScroll = onScroll
        if coordinator.fontSize != fontSize {
            // Keep the reader on the same sentence when the text reflows.
            let anchor = coordinator.firstVisibleCharacter(in: view)
            coordinator.fontSize = fontSize
            coordinator.highlighted = nil
            view.attributedText = Self.attributed(text, fontSize: fontSize)
            coordinator.scroll(view, toCharacter: anchor)
        }
        coordinator.apply(highlight, in: view)
    }

    /// Builds the serif body text with spacing scaled to `fontSize`.
    private static func attributed(_ text: String, fontSize: CGFloat) -> NSAttributedString {
        let descriptor = UIFontDescriptor.preferredFontDescriptor(withTextStyle: .body).withDesign(.serif)
            ?? UIFontDescriptor.preferredFontDescriptor(withTextStyle: .body)
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineSpacing = fontSize * 0.35
        paragraph.paragraphSpacing = fontSize * 0.6
        return NSAttributedString(string: text, attributes: [
            .font: UIFont(descriptor: descriptor, size: fontSize),
            .foregroundColor: UIColor.label,
            .paragraphStyle: paragraph,
        ])
    }

    final class ReaderTextView: UITextView {
        /// Runs once, on the first layout with a real width.
        var onFirstLayout: (() -> Void)?

        override func layoutSubviews() {
            super.layoutSubviews()
            if bounds.width > 0, let onFirstLayout {
                self.onFirstLayout = nil
                onFirstLayout()
            }
        }
    }

    final class Coordinator: NSObject, UITextViewDelegate {
        var onScroll: (NSRange, Bool) -> Void
        /// Font size the current attributed text was built with.
        var fontSize: CGFloat = 0
        /// Range currently carrying the highlight attribute.
        var highlighted: NSRange?
        /// Throttles scroll reports while the user is scrolling.
        private var lastReport = Date.distantPast

        init(onScroll: @escaping (NSRange, Bool) -> Void) {
            self.onScroll = onScroll
        }

        /// Scrolls so character `offset` sits at the top, clamped to the content.
        func scroll(_ view: UITextView, toCharacter offset: Int) {
            guard let rect = rect(ofCharacter: offset, in: view) else { return }
            let maxY = max(view.contentSize.height - view.bounds.height + view.adjustedContentInset.bottom, -view.adjustedContentInset.top)
            let y = min(rect.minY + view.textContainerInset.top - view.adjustedContentInset.top, maxY)
            view.setContentOffset(CGPoint(x: 0, y: max(y, -view.adjustedContentInset.top)), animated: false)
        }

        /// Offset of the first character at the top of the visible area.
        func firstVisibleCharacter(in view: UITextView) -> Int {
            character(atY: view.contentOffset.y + view.adjustedContentInset.top, in: view)
        }

        /// Reports the visible character range and whether the end of the text is reached.
        func report(_ view: UITextView) {
            lastReport = .now
            let first = firstVisibleCharacter(in: view)
            let last = character(atY: view.contentOffset.y + view.bounds.height - view.adjustedContentInset.bottom, in: view)
            let scrollable = view.contentSize.height > view.bounds.height - view.adjustedContentInset.top - view.adjustedContentInset.bottom
            let atEnd = scrollable && view.contentOffset.y + view.bounds.height >= view.contentSize.height + view.adjustedContentInset.bottom - 24
            onScroll(NSRange(location: first, length: max(last - first, 0)), atEnd)
        }

        /// Moves the highlight attribute to `highlight` and scrolls to follow it when it leaves the screen.
        func apply(_ highlight: NSRange?, in view: UITextView) {
            guard highlight != highlighted else { return }
            // Attribute-only edits: glyphs and line breaks stay, so this doesn't re-lay out the book.
            let storage = view.textStorage
            let length = storage.length
            storage.beginEditing()
            if let highlighted, NSMaxRange(highlighted) <= length {
                storage.removeAttribute(.backgroundColor, range: highlighted)
            }
            highlighted = highlight
            if let highlight, NSMaxRange(highlight) <= length {
                storage.addAttribute(.backgroundColor, value: UIColor.systemYellow.withAlphaComponent(0.45), range: highlight)
            }
            storage.endEditing()
            guard let highlight, NSMaxRange(highlight) <= length else { return }

            // Follow the voice: when the word leaves the screen, bring it to the upper third.
            guard let rect = rect(ofCharacter: highlight.location, in: view) else { return }
            let wordY = rect.minY + view.textContainerInset.top
            let top = view.contentOffset.y + view.adjustedContentInset.top
            let bottom = view.contentOffset.y + view.bounds.height - view.adjustedContentInset.bottom
            if wordY < top || wordY + rect.height > bottom - 40 {
                let maxY = max(view.contentSize.height - view.bounds.height + view.adjustedContentInset.bottom, 0)
                let target = min(max(wordY - view.bounds.height / 3, -view.adjustedContentInset.top), maxY)
                view.setContentOffset(CGPoint(x: 0, y: target), animated: true)
            }
        }

        // MARK: UIScrollViewDelegate

        func scrollViewDidScroll(_ scrollView: UIScrollView) {
            guard let view = scrollView as? UITextView, Date.now.timeIntervalSince(lastReport) > 0.5 else { return }
            report(view)
        }

        func scrollViewDidEndDragging(_ scrollView: UIScrollView, willDecelerate decelerate: Bool) {
            if !decelerate, let view = scrollView as? UITextView { report(view) }
        }

        func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
            if let view = scrollView as? UITextView { report(view) }
        }

        func scrollViewDidEndScrollingAnimation(_ scrollView: UIScrollView) {
            if let view = scrollView as? UITextView { report(view) }
        }

        // MARK: Layout helpers

        /// Bounding rect of character `offset` in text-container coordinates.
        private func rect(ofCharacter offset: Int, in view: UITextView) -> CGRect? {
            let length = view.textStorage.length
            guard length > 0 else { return nil }
            let characterRange = NSRange(location: min(max(offset, 0), length - 1), length: 1)
            let layoutManager = view.layoutManager
            layoutManager.ensureLayout(forCharacterRange: characterRange)
            let glyphRange = layoutManager.glyphRange(forCharacterRange: characterRange, actualCharacterRange: nil)
            return layoutManager.boundingRect(forGlyphRange: glyphRange, in: view.textContainer)
        }

        /// Character index at vertical content position `contentY`.
        private func character(atY contentY: CGFloat, in view: UITextView) -> Int {
            let layoutManager = view.layoutManager
            let point = CGPoint(x: 0, y: max(contentY - view.textContainerInset.top, 0))
            let glyph = layoutManager.glyphIndex(for: point, in: view.textContainer)
            return layoutManager.characterIndexForGlyph(at: glyph)
        }
    }
}
