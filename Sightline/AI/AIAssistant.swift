// SPDX-License-Identifier: GPL-3.0-or-later
import SightlineCore
import AppKit
import Observation

/// Connects the AI panel to the editor's NSTextView so selections can be read and accepted
/// rewrites applied through the text system (one undoable edit, ⌘Z restores the original).
@MainActor @Observable
final class EditorBridge {
    @ObservationIgnored weak var textView: NSTextView?
    private(set) var hasSelection = false

    func selectionChanged() {
        hasSelection = (textView?.selectedRange().length ?? 0) > 0
    }

    var selection: (range: NSRange, text: String)? {
        guard let tv = textView else { return nil }
        let r = tv.selectedRange()
        guard r.length > 0 else { return nil }
        return (r, (tv.string as NSString).substring(with: r))
    }

    var fullText: String { textView?.string ?? "" }

    /// Replaces `range` as a user edit, so undo, the dirty flag and highlighting all follow.
    func replace(_ range: NSRange, with text: String, actionName: String) -> Bool {
        guard let tv = textView, tv.shouldChangeText(in: range, replacementString: text) else { return false }
        tv.textStorage?.replaceCharacters(in: range, with: text)
        tv.didChangeText()
        tv.undoManager?.setActionName(actionName)
        let applied = NSRange(location: range.location, length: (text as NSString).length)
        tv.setSelectedRange(applied)
        tv.scrollRangeToVisible(applied)
        tv.window?.makeFirstResponder(tv)
        return true
    }
}

/// State of the editor's AI side panel (D69).
@MainActor @Observable
final class AIAssistant {
    enum Scope: String { case selection, script }

    struct Proposal {
        let scope: Scope
        let range: NSRange
        let original: String
        var revised: String
        let documentID: UUID
    }

    enum Phase {
        case idle
        case running(wordsReceived: Int, part: Int, of: Int)
        case review(Proposal)
        case failed(String)
    }

    var phase: Phase = .idle
    var instruction = ""
    /// Set when a cloud provider hasn't been acknowledged yet; the panel asks before sending (D68).
    var pendingCloudConfirmation: (destination: String, scope: Scope)?

    let editor = EditorBridge()
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private var lastProvider: AIProviderKind = .apple
    @ObservationIgnored var onFinish: ((_ provider: AIProviderKind, _ scope: Scope, _ outcome: String) -> Void)?

    var isRunning: Bool { if case .running = phase { true } else { false } }

    func request(_ scope: Scope, settings: AppSettings, documentID: UUID?) {
        if let dest = settings.s.ai.cloudDestination, !settings.s.ai.acknowledgedCloud.contains(dest) {
            pendingCloudConfirmation = (dest, scope)
            return
        }
        start(scope, settings: settings, documentID: documentID)
    }

    func confirmCloud(settings: AppSettings, documentID: UUID?) {
        guard let pending = pendingCloudConfirmation else { return }
        settings.s.ai.acknowledgedCloud.insert(pending.destination)
        pendingCloudConfirmation = nil
        start(pending.scope, settings: settings, documentID: documentID)
    }

    private func start(_ scope: Scope, settings: AppSettings, documentID: UUID?) {
        guard let documentID else { return }
        let target: (range: NSRange, text: String)
        switch scope {
        case .selection:
            guard let sel = editor.selection else { phase = .failed("Select some text in the editor first."); return }
            target = sel
        case .script:
            let text = editor.fullText
            target = (NSRange(location: 0, length: (text as NSString).length), text)
        }
        guard !target.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            phase = .failed("There's no text to improve."); return
        }
        let ai = settings.s.ai
        let client: any AIClient
        do { client = try ai.makeClient() } catch { phase = .failed(error.localizedDescription); return }

        let system = AIRewrite.system(template: ai.library.selected, extra: instruction)
        let pieces = client.maxWordsPerRequest.map { AIRewrite.chunks(target.text, maxWords: $0) } ?? [target.text]
        let isExcerpt = scope == .selection || pieces.count > 1
        let provider = ai.provider
        phase = .running(wordsReceived: 0, part: 1, of: pieces.count)

        task = Task { [weak self] in
            var revised: [String] = []
            do {
                for (i, piece) in pieces.enumerated() {
                    try Task.checkCancellation()
                    self?.phase = .running(wordsReceived: 0, part: i + 1, of: pieces.count)
                    let out = try await client.complete(system: system, user: AIRewrite.user(text: piece, isExcerpt: isExcerpt)) { n in
                        Task { @MainActor in
                            if case .running(_, let p, let of) = self?.phase { self?.phase = .running(wordsReceived: n, part: p, of: of) }
                        }
                    }
                    revised.append(AIRewrite.clean(out, matching: piece))
                }
                let joined = pieces.count == 1 ? revised[0] : AIRewrite.clean(revised.joined(separator: "\n\n"), matching: target.text)
                self?.phase = .review(Proposal(scope: scope, range: target.range, original: target.text, revised: joined, documentID: documentID))
            } catch is CancellationError {
                self?.phase = .idle
            } catch let e as URLError where e.code == .cancelled {
                self?.phase = .idle
            } catch {
                self?.phase = .failed(error.localizedDescription)
                self?.onFinish?(provider, scope, "failed")
            }
        }
        lastProvider = provider
    }

    func cancel() {
        task?.cancel()
        task = nil
        phase = .idle
    }

    /// Applies the proposal as one undoable edit. Fails if the original text has since changed.
    func accept(activeDocumentID: UUID?) {
        guard case .review(let p) = phase else { return }
        guard p.documentID == activeDocumentID else {
            phase = .failed("Switch back to the script this suggestion was made for."); return
        }
        guard let range = AIRewrite.resolveRange(in: editor.fullText, original: p.original, hint: p.range) else {
            phase = .failed("The original text has changed since the suggestion was made, so it wasn't applied."); return
        }
        let ok = editor.replace(range, with: p.revised, actionName: "AI Rewrite")
        phase = ok ? .idle : .failed("The editor didn't accept the change.")
        if ok { onFinish?(lastProvider, p.scope, "accepted") }
    }

    func reject() {
        if case .review(let p) = phase { onFinish?(lastProvider, p.scope, "rejected") }
        phase = .idle
    }
}
