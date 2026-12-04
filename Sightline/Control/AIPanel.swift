// SPDX-License-Identifier: GPL-3.0-or-later
import SightlineCore
import SwiftUI

/// Editor side panel for AI script assist (D46): template, one-off instruction, improve
/// selection or whole script, then review before/after and accept or reject.
struct AIPanel: View {
    @Environment(AppModel.self) private var app
    let documentID: UUID

    var body: some View {
        @Bindable var settings = app.settings
        @Bindable var ai = app.ai
        let lib = settings.s.ai.library
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                ProviderLine()

                VStack(alignment: .leading, spacing: 6) {
                    Text("Template").font(.headline)
                    Picker("Template", selection: Binding(
                        get: { lib.selected?.id },
                        set: { settings.s.ai.library.selectedID = $0 })) {
                        ForEach(lib.templates) { Text($0.name).tag(Optional($0.id)) }
                    }
                    .labelsHidden()
                    if let t = lib.selected {
                        Text(t.instruction).font(.caption).foregroundStyle(.secondary).lineLimit(4).help(t.instruction)
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Extra instruction").font(.headline)
                    TextField("Optional, e.g. “keep it under 3 minutes”", text: $ai.instruction, axis: .vertical)
                        .lineLimit(2...5)
                        .textFieldStyle(.roundedBorder)
                }

                HStack {
                    Button("Improve Selection") { request(.selection) }
                        .disabled(!ai.editor.hasSelection || ai.isRunning)
                    Button("Improve Whole Script") { request(.script) }
                        .disabled(ai.isRunning)
                }

                Divider()
                PhaseView(documentID: documentID)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .alert("Send script text to \(ai.pendingCloudConfirmation?.destination ?? "")?",
               isPresented: Binding(get: { ai.pendingCloudConfirmation != nil }, set: { if !$0 { ai.pendingCloudConfirmation = nil } })) {
            Button("Continue") { ai.confirmCloud(settings: app.settings, documentID: documentID) }
            Button("Cancel", role: .cancel) { ai.pendingCloudConfirmation = nil }
        } message: {
            Text("This provider runs in the cloud. When you press an AI button, Sightline sends the text you're improving and your instruction to \(ai.pendingCloudConfirmation?.destination ?? "it"), under your account and that provider's privacy terms. Nothing is sent otherwise. You won't be asked again for this provider.")
        }
    }

    private func request(_ scope: AIAssistant.Scope) {
        app.ai.request(scope, settings: app.settings, documentID: documentID)
    }
}

private struct ProviderLine: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        let ai = app.settings.s.ai
        HStack(spacing: 6) {
            Image(systemName: ai.cloudDestination == nil ? "lock.laptopcomputer" : "cloud")
                .foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 1) {
                Text(ai.provider.shortLabel).bold()
                Text(ai.cloudDestination.map { "Sends text to \($0) when you ask" } ?? "Stays on this Mac")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            SettingsLink { Text("Settings…") }.controlSize(.small)
        }
    }
}

private struct PhaseView: View {
    @Environment(AppModel.self) private var app
    let documentID: UUID

    var body: some View {
        switch app.ai.phase {
        case .idle:
            Text("Select text in the editor, or improve the whole script. You review every change before it's applied, and ⌘Z undoes it.")
                .font(.callout).foregroundStyle(.secondary)
        case .running(let words, let part, let of):
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    ProgressView().controlSize(.small)
                    Text(of > 1 ? "Rewriting part \(part) of \(of)…" : "Rewriting…")
                    if words > 0 { Text("\(words) words").monospacedDigit().foregroundStyle(.secondary) }
                }
                Button("Cancel") { app.ai.cancel() }
            }
        case .failed(let message):
            VStack(alignment: .leading, spacing: 8) {
                Label(message, systemImage: "exclamationmark.triangle").foregroundStyle(.orange)
                Button("Dismiss") { app.ai.phase = .idle }
            }
        case .review(let p):
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Button("Accept") { app.ai.accept(activeDocumentID: app.store.active?.id) }
                        .keyboardShortcut(.return, modifiers: .command)
                        .buttonStyle(.borderedProminent)
                    Button("Reject") { app.ai.reject() }
                    Spacer()
                    Text(wordDelta(p)).font(.caption).monospacedDigit().foregroundStyle(.secondary)
                }
                Comparison(title: "After", text: p.revised, tint: .green)
                Comparison(title: "Before", text: p.original, tint: .secondary)
            }
        }
    }

    private func wordDelta(_ p: AIAssistant.Proposal) -> String {
        let a = p.original.split(whereSeparator: \.isWhitespace).count
        let b = p.revised.split(whereSeparator: \.isWhitespace).count
        return "\(a) → \(b) words"
    }
}

private struct Comparison: View {
    let title: String
    let text: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption.bold()).foregroundStyle(tint)
            Text(text)
                .font(.system(size: 12, design: .monospaced))
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(8)
                .background(.quaternary.opacity(0.5), in: .rect(cornerRadius: 6))
        }
    }
}
