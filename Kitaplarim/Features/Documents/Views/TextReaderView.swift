//
//  TextReaderView.swift
//  Kitaplarim
//
//  Read-only UITextView for whole plain-text books (SwiftUI Text is too slow at this size).
//  TextKit 1 is used on purpose: it maps scroll offsets <-> character offsets cheaply with
//  non-contiguous layout and supports temporary highlight attributes.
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
        var fontSize: CGFloat = 0
        var highlighted: NSRange?
        private var lastReport = Date.distantPast

        init(onScroll: @escaping (NSRange, Bool) -> Void) {
            self.onScroll = onScroll
        }

        func scroll(_ view: UITextView, toCharacter offset: Int) {
            guard let rect = rect(ofCharacter: offset, in: view) else { return }
            let maxY = max(view.contentSize.height - view.bounds.height + view.adjustedContentInset.bottom, -view.adjustedContentInset.top)
            let y = min(rect.minY + view.textContainerInset.top - view.adjustedContentInset.top, maxY)
            view.setContentOffset(CGPoint(x: 0, y: max(y, -view.adjustedContentInset.top)), animated: false)
        }

        func firstVisibleCharacter(in view: UITextView) -> Int {
            character(atY: view.contentOffset.y + view.adjustedContentInset.top, in: view)
        }

        func report(_ view: UITextView) {
            lastReport = .now
            let first = firstVisibleCharacter(in: view)
            let last = character(atY: view.contentOffset.y + view.bounds.height - view.adjustedContentInset.bottom, in: view)
            let scrollable = view.contentSize.height > view.bounds.height - view.adjustedContentInset.top - view.adjustedContentInset.bottom
            let atEnd = scrollable && view.contentOffset.y + view.bounds.height >= view.contentSize.height + view.adjustedContentInset.bottom - 24
            onScroll(NSRange(location: first, length: max(last - first, 0)), atEnd)
        }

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

        private func rect(ofCharacter offset: Int, in view: UITextView) -> CGRect? {
            let length = view.textStorage.length
            guard length > 0 else { return nil }
            let characterRange = NSRange(location: min(max(offset, 0), length - 1), length: 1)
            let layoutManager = view.layoutManager
            layoutManager.ensureLayout(forCharacterRange: characterRange)
            let glyphRange = layoutManager.glyphRange(forCharacterRange: characterRange, actualCharacterRange: nil)
            return layoutManager.boundingRect(forGlyphRange: glyphRange, in: view.textContainer)
        }

        private func character(atY contentY: CGFloat, in view: UITextView) -> Int {
            let layoutManager = view.layoutManager
            let point = CGPoint(x: 0, y: max(contentY - view.textContainerInset.top, 0))
            let glyph = layoutManager.glyphIndex(for: point, in: view.textContainer)
            return layoutManager.characterIndexForGlyph(at: glyph)
        }
    }
}
