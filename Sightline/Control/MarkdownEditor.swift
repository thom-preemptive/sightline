// SPDX-License-Identifier: GPL-3.0-or-later
import SightlineCore
import AppKit
import SwiftUI

/// Request to select a source line in the editor (jump-to-line, D9).
struct EditorJump: Equatable {
    let line: Int
    let id = UUID()
}

/// Plain-text Markdown editor with lightweight syntax highlighting.
struct MarkdownEditor: NSViewRepresentable {
    @Binding var text: String
    var jump: EditorJump?
    /// Lets the AI panel read the selection and apply undoable edits (D46).
    var bridge: EditorBridge?

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeNSView(context: Context) -> NSScrollView {
        let scroll = NSTextView.scrollableTextView()
        let tv = scroll.documentView as! NSTextView
        tv.delegate = context.coordinator
        tv.isRichText = false
        tv.allowsUndo = true
        tv.isAutomaticQuoteSubstitutionEnabled = false
        tv.isAutomaticDashSubstitutionEnabled = false
        tv.isAutomaticTextReplacementEnabled = false
        tv.isAutomaticSpellingCorrectionEnabled = false
        tv.textContainerInset = NSSize(width: 8, height: 10)
        tv.font = MarkdownHighlighter.baseFont
        tv.string = text
        MarkdownHighlighter.apply(to: tv.textStorage!)
        context.coordinator.textView = tv
        bridge?.textView = tv
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        context.coordinator.parent = self
        guard let tv = context.coordinator.textView else { return }
        if tv.string != text {
            // External change (reload / take-theirs): keep the cursor where it was if possible.
            let sel = tv.selectedRange()
            tv.string = text
            MarkdownHighlighter.apply(to: tv.textStorage!)
            tv.setSelectedRange(NSRange(location: min(sel.location, (text as NSString).length), length: 0))
        }
        if let jump, jump != context.coordinator.lastJump {
            context.coordinator.lastJump = jump
            let ns = text as NSString
            var start = 0
            for _ in 0..<jump.line {
                let r = ns.range(of: "\n", range: NSRange(location: start, length: ns.length - start))
                guard r.location != NSNotFound else { break }
                start = r.location + 1
            }
            let lineRange = ns.lineRange(for: NSRange(location: min(start, ns.length), length: 0))
            tv.window?.makeFirstResponder(tv)
            tv.setSelectedRange(lineRange)
            tv.scrollRangeToVisible(lineRange)
            tv.showFindIndicator(for: lineRange)
        }
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: MarkdownEditor
        weak var textView: NSTextView?
        var lastJump: EditorJump?

        init(_ parent: MarkdownEditor) { self.parent = parent }

        func textDidChange(_ notification: Notification) {
            guard let tv = textView else { return }
            MarkdownHighlighter.apply(to: tv.textStorage!)
            parent.text = tv.string
        }

        func textViewDidChangeSelection(_ notification: Notification) {
            parent.bridge?.selectionChanged()
        }
    }
}

@MainActor enum MarkdownHighlighter {
    static let baseFont = NSFont.monospacedSystemFont(ofSize: 13, weight: .regular)

    private static let rules: [(NSRegularExpression, [NSAttributedString.Key: Any])] = {
        func re(_ p: String, _ o: NSRegularExpression.Options = [.anchorsMatchLines]) -> NSRegularExpression {
            try! NSRegularExpression(pattern: p, options: o)
        }
        let bold = NSFont.monospacedSystemFont(ofSize: 13, weight: .bold)
        let heading = NSFont.monospacedSystemFont(ofSize: 14, weight: .heavy)
        let italic = NSFontManager.shared.convert(baseFont, toHaveTrait: .italicFontMask)
        return [
            (re(#"^#{1,6}\s.*$"#), [.font: heading, .foregroundColor: NSColor.systemOrange]),
            (re(#"^\s*(?:[-*+]|\d+[.)])\s"#), [.foregroundColor: NSColor.systemTeal]),
            (re(#"^>.*$"#), [.foregroundColor: NSColor.secondaryLabelColor]),
            (re(#"(\*\*|__)(?=\S).+?(?<=\S)\1"#), [.font: bold]),
            (re(#"(?<![*_])([*_])(?=\S)[^*_\n]+?(?<=\S)\1(?![*_])"#), [.font: italic]),
            (re(#"`[^`\n]+`"#), [.foregroundColor: NSColor.systemPink]),
            (re(#"!?\[[^\]\n]*\]\([^)\n]*\)"#), [.foregroundColor: NSColor.linkColor]),
            (re(#"^(```|~~~)[\s\S]*?^\1"#, [.anchorsMatchLines]), [.foregroundColor: NSColor.tertiaryLabelColor]),
            // Stage directions (never read aloud).
            (re(#"<!--[\s\S]*?-->"#, []), [.foregroundColor: NSColor.systemPurple, .font: italic]),
        ]
    }()

    static func apply(to storage: NSTextStorage) {
        let full = NSRange(location: 0, length: storage.length)
        storage.beginEditing()
        storage.setAttributes([.font: baseFont, .foregroundColor: NSColor.textColor], range: full)
        for (regex, attrs) in rules {
            regex.enumerateMatches(in: storage.string, range: full) { m, _, _ in
                if let r = m?.range { storage.addAttributes(attrs, range: r) }
            }
        }
        storage.endEditing()
    }
}
