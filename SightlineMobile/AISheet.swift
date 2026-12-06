// SPDX-License-Identifier: GPL-3.0-or-later
import Observation
import SightlineCore
import SwiftUI

/// State for AI assist on iOS (D69): one rewrite at a time, reviewed before it touches the script.
@MainActor @Observable
final class MobileAI {
    struct Target {
        let range: NSRange
        let text: String
        let isSelection: Bool
    }

    enum Phase {
        case idle
        case running(AIRewriteRunner.Progress)
        case review(Target, revised: String)
        case failed(String)
    }

    var phase: Phase = .idle
    var instruction = ""
    /// Cloud host awaiting the one-time "this sends text to…" confirmation (D68).
    var pendingCloud: String?
    @ObservationIgnored private var pendingTarget: Target?
    @ObservationIgnored private var task: Task<Void, Never>?

    var isRunning: Bool { if case .running = phase { true } else { false } }

    func request(_ target: Target, settings: AppSettings) {
        if let dest = settings.s.ai.cloudDestination, !settings.s.ai.acknowledgedCloud.contains(dest) {
            pendingTarget = target
            pendingCloud = dest
            return
        }
        start(target, settings: settings)
    }

    func confirmCloud(settings: AppSettings) {
        guard let dest = pendingCloud, let target = pendingTarget else { return }
        settings.s.ai.acknowledgedCloud.insert(dest)
        pendingCloud = nil
        pendingTarget = nil
        start(target, settings: settings)
    }

    private func start(_ target: Target, settings: AppSettings) {
        guard !target.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            phase = .failed("There's no text to improve."); return
        }
        let ai = settings.s.ai
        let client: any AIClient
        do { client = try AIRewriteRunner.client(for: ai) } catch { phase = .failed(error.localizedDescription); return }
        let instruction = instruction
        phase = .running(.init(wordsReceived: 0, part: 1, of: 1))
        task = Task { [weak self] in
            do {
                let revised = try await AIRewriteRunner.run(
                    target.text, isSelection: target.isSelection, ai: ai, instruction: instruction, client: client
                ) { p in
                    guard let self, self.isRunning else { return }
                    self.phase = .running(p)
                }
                self?.phase = .review(target, revised: revised)
            } catch where AIRewriteRunner.isCancellation(error) {
                self?.phase = .idle
            } catch {
                self?.phase = .failed(error.localizedDescription)
            }
        }
    }

    func cancel() {
        task?.cancel()
        task = nil
        phase = .idle
    }

    /// Applies the reviewed rewrite to `text`. Returns false if the original passage has changed.
    func accept(into text: inout String) -> Bool {
        guard case .review(let target, let revised) = phase else { return false }
        guard let range = AIRewrite.resolveRange(in: text, original: target.text, hint: target.range) else {
            phase = .failed("The original text has changed since the suggestion was made, so it wasn't applied.")
            return false
        }
        text = (text as NSString).replacingCharacters(in: range, with: revised)
        phase = .idle
        return true
    }
}

/// Sheet for rewriting the selection or the whole script with the configured AI provider.
struct AISheet: View {
    @Binding var text: String
    /// Selection in the editor when the sheet opened, if any.
    let selection: NSRange?
    @Environment(MobileModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var useSelection = true

    var body: some View {
        @Bindable var ai = model.ai
        @Bindable var settings = model.settings
        NavigationStack {
            Group {
                switch ai.phase {
                case .idle: setup
                case .running(let p): running(p)
                case .review(let target, let revised): review(target, revised)
                case .failed(let message): failed(message)
                }
            }
            .navigationTitle("AI Assist")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { ai.cancel(); dismiss() }
                }
            }
            .alert("Send script text to \(ai.pendingCloud ?? "")?", isPresented: Binding(
                get: { ai.pendingCloud != nil }, set: { if !$0 { ai.pendingCloud = nil } })
            ) {
                Button("Continue") { ai.confirmCloud(settings: model.settings) }
                Button("Cancel", role: .cancel) { ai.pendingCloud = nil }
            } message: {
                Text("The text you're improving goes to this provider under your API key. Sightline asks once per provider.")
            }
        }
        .onAppear { useSelection = selection != nil }
        .interactiveDismissDisabled(ai.isRunning)
    }

    private var setup: some View {
        @Bindable var ai = model.ai
        @Bindable var settings = model.settings
        let s = settings.s.ai
        return Form {
            Section {
                if selection != nil {
                    Picker("Rewrite", selection: $useSelection) {
                        Text("Selection").tag(true)
                        Text("Whole script").tag(false)
                    }
                    .pickerStyle(.segmented)
                }
                Picker("Template", selection: $settings.s.ai.library.selectedID) {
                    ForEach(s.library.templates) { Text($0.name).tag(Optional($0.id)) }
                }
                TextField("Extra instruction (optional)", text: $ai.instruction, axis: .vertical)
                    .lineLimit(1...4)
            }
            Section {
                Button("Rewrite") { run() }
                    .frame(maxWidth: .infinity)
                    .fontWeight(.semibold)
            } footer: {
                Label(s.cloudDestination.map { "\(s.provider.shortLabel): sends text to \($0) when you tap Rewrite." }
                      ?? "\(s.provider.shortLabel): stays on this device.",
                      systemImage: s.cloudDestination == nil ? "lock.iphone" : "cloud")
            }
            Section {
                NavigationLink("AI Settings") { AISettingsForm(settings: model.settings).navigationTitle("AI Settings") }
            }
        }
    }

    private func running(_ p: AIRewriteRunner.Progress) -> some View {
        VStack(spacing: 16) {
            ProgressView()
            Text(p.of > 1 ? "Part \(p.part) of \(p.of) · \(p.wordsReceived) words" : "\(p.wordsReceived) words")
                .monospacedDigit().foregroundStyle(.secondary)
            Button("Cancel", role: .cancel) { model.ai.cancel() }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func review(_ target: MobileAI.Target, _ revised: String) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                passage("Suggested", revised, emphasized: true)
                passage("Original", target.text, emphasized: false)
            }
            .padding()
        }
        .safeAreaInset(edge: .bottom) {
            HStack {
                Button("Reject", role: .destructive) { model.ai.phase = .idle }
                    .buttonStyle(.bordered)
                Spacer()
                Button("Accept") { if model.ai.accept(into: &text) { dismiss() } }
                    .buttonStyle(.borderedProminent)
            }
            .controlSize(.large)
            .padding()
            .background(.bar)
        }
    }

    private func passage(_ title: String, _ body: String, emphasized: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.headline)
            Text(body)
                .font(.system(.callout, design: .monospaced))
                .foregroundStyle(emphasized ? .primary : .secondary)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(.quaternary.opacity(emphasized ? 0.6 : 0.3), in: .rect(cornerRadius: 10))
        }
    }

    private func failed(_ message: String) -> some View {
        ContentUnavailableView {
            Label("Couldn't rewrite", systemImage: "exclamationmark.triangle")
        } description: {
            Text(message)
        } actions: {
            Button("Back") { model.ai.phase = .idle }
        }
    }

    private func run() {
        let ns = text as NSString
        let target: MobileAI.Target
        if useSelection, let r = selection, NSMaxRange(r) <= ns.length, r.length > 0 {
            target = .init(range: r, text: ns.substring(with: r), isSelection: true)
        } else {
            target = .init(range: NSRange(location: 0, length: ns.length), text: text, isSelection: false)
        }
        model.ai.request(target, settings: model.settings)
    }
}
