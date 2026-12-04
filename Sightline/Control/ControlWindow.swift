// SPDX-License-Identifier: GPL-3.0-or-later
import SightlineCore
import SwiftUI

/// Control window: session list, Markdown editor, transport and quick settings (D7–D9).
struct ControlWindow: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        @Bindable var app = app
        NavigationSplitView {
            DocumentSidebar()
                .navigationSplitViewColumnWidth(min: 180, ideal: 220)
        } detail: {
            if let doc = app.store.active {
                EditorPane(doc: doc)
            } else {
                ContentUnavailableView {
                    Label("No Script Open", systemImage: "text.alignleft")
                } description: {
                    Text("Open or create a Markdown script to start.")
                } actions: {
                    Button("Open…") { app.store.presentOpenPanel() }
                    Button("New Script…") { app.store.createNew() }
                }
            }
        }
        .toolbar { TransportToolbar() }
        .frame(minWidth: 760, minHeight: 420)
        .sheet(isPresented: $app.showConsent) { TelemetryConsentView() }
        .alert("Something went wrong", isPresented: Binding(get: { app.store.lastError != nil }, set: { if !$0 { app.store.lastError = nil } })) {
            Button("OK") { app.store.lastError = nil }
        } message: {
            Text(app.store.lastError ?? "")
        }
    }
}

private struct DocumentSidebar: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        @Bindable var store = app.store
        List(selection: $store.activeID) {
            Section("Session") {
                ForEach(store.documents) { doc in
                    HStack {
                        Image(systemName: doc.missing ? "exclamationmark.triangle" : "doc.text")
                            .foregroundStyle(doc.missing ? .orange : .secondary)
                        Text(doc.name).lineLimit(1)
                        Spacer()
                        if doc.isDirty { Circle().fill(.secondary).frame(width: 6, height: 6).help("Unsaved changes") }
                    }
                    .tag(doc.id)
                    .contextMenu {
                        Button("Save") { store.save(doc) }.disabled(!doc.isDirty)
                        Button("Show in Finder") { doc.revealInFinder() }
                        Divider()
                        Button("Remove from Session") { store.confirmAndRemove(doc) }
                        Button("Move to Trash…", role: .destructive) { store.confirmAndTrash(doc) }
                    }
                }
                .onMove { store.move(from: $0, to: $1) }
            }
        }
        .safeAreaInset(edge: .bottom) {
            HStack {
                Button { store.presentOpenPanel() } label: { Image(systemName: "plus") }.help("Open scripts…")
                Button { store.createNew() } label: { Image(systemName: "square.and.pencil") }.help("New script…")
                Spacer()
            }
            .buttonStyle(.borderless)
            .padding(8)
        }
    }
}

private struct EditorPane: View {
    @Environment(AppModel.self) private var app
    @Bindable var doc: ScriptDocument
    @AppStorage("aiPanelShown") private var showAI = false

    var body: some View {
        @Bindable var app = app
        VStack(spacing: 0) {
            if doc.conflictText != nil {
                HStack {
                    Image(systemName: "arrow.triangle.2.circlepath").foregroundStyle(.orange)
                    Text("“\(doc.name)” changed on disk while you have unsaved edits.")
                    Spacer()
                    Button("Keep Mine") { try? doc.keepMine() }
                    Button("Take Theirs") { doc.takeTheirs() }
                }
                .padding(8)
                .background(.orange.opacity(0.12))
            }
            if doc.missing {
                Label("The file was moved or deleted. Save to recreate it.", systemImage: "exclamationmark.triangle")
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(8)
                    .background(.yellow.opacity(0.12))
            }
            HSplitView {
                MarkdownEditor(text: $doc.text, jump: app.editorJump, bridge: app.ai.editor)
                    .frame(minWidth: 280)
                ScriptPreview(script: app.engine.script, currentWord: app.engine.wordIndex) { app.seek(to: Double($0)) }
                    .frame(minWidth: 220)
            }
            StatusBar()
        }
        .navigationTitle(doc.name)
        .navigationSubtitle(doc.isDirty ? "Edited" : "")
        .inspector(isPresented: $showAI) {
            AIPanel(documentID: doc.id)
                .inspectorColumnWidth(min: 260, ideal: 310, max: 460)
        }
        .toolbar {
            ToolbarItem {
                Button { showAI.toggle() } label: { Label("AI Assist", systemImage: "sparkles") }
                    .help("AI script assist")
            }
        }
    }
}

/// Reading-style preview; click a paragraph to move the prompter there.
private struct ScriptPreview: View {
    let script: Script
    let currentWord: Int
    let onSelect: (Int) -> Void

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(script.blocks) { block in
                        let isCurrent = block.wordRange?.contains(currentWord) ?? false
                        BlockView(block: block, fontSize: 14, readUpTo: -1)
                            .padding(6)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(isCurrent ? Color.accentColor.opacity(0.35) : .clear, in: .rect(cornerRadius: 6))
                            .contentShape(Rectangle())
                            .onTapGesture { if let r = block.wordRange { onSelect(r.lowerBound) } }
                            .id(block.id)
                    }
                }
                .padding(10)
            }
            .background(Color.black)
            .onChange(of: script.blockIndex(containing: currentWord)) { _, i in
                if let i { withAnimation { proxy.scrollTo(script.blocks[i].id, anchor: .center) } }
            }
        }
    }
}

private struct StatusBar: View {
    @Environment(AppModel.self) private var app
    var body: some View {
        let (color, label) = app.pacingIndicator
        HStack(spacing: 10) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(label)
            if case .failed(let msg) = app.voice.status { Text(msg).foregroundStyle(.orange).lineLimit(1).help(msg) }
            if case .starting(let msg) = app.voice.status { Text(msg).foregroundStyle(.secondary) }
            Spacer()
            if app.voice.isRunning {
                ProgressView(value: app.voice.level).frame(width: 60).help("Microphone level")
            }
            Text("\(app.engine.wordIndex) / \(app.engine.script.wordCount) words")
                .monospacedDigit().foregroundStyle(.secondary)
        }
        .font(.caption)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(.bar)
    }
}

private struct TransportToolbar: ToolbarContent {
    @Environment(AppModel.self) private var app

    var body: some ToolbarContent {
        @Bindable var settings = app.settings
        ToolbarItemGroup(placement: .navigation) {
            Button { app.perform(.stepBack) } label: { Image(systemName: "backward.end") }.help("Previous paragraph")
            Button { app.togglePlay() } label: {
                Image(systemName: app.engine.isPlaying ? "pause.fill" : "play.fill")
            }
            .help("Play / Pause (⌃⌥Space)")
            .disabled(app.engine.script.wordCount == 0)
            Button { app.perform(.stepForward) } label: { Image(systemName: "forward.end") }.help("Next paragraph")
        }
        ToolbarItemGroup(placement: .primaryAction) {
            Picker("Mode", selection: Binding(get: { app.engine.mode }, set: { app.setMode($0) })) {
                ForEach(DisplayMode.allCases) { Text($0.label).tag($0) }
            }
            .pickerStyle(.menu)
            .help("Display mode (⌃⌥M)")

            Picker("Voice", selection: Binding(get: { app.settings.s.voiceMode }, set: { app.setVoiceMode($0) })) {
                ForEach(VoiceMode.allCases) { Text($0.label).tag($0) }
            }
            .help("Voice pacing")

            HStack(spacing: 4) {
                Image(systemName: "speedometer")
                Slider(value: $settings.s.wpm, in: AppSettings.wpmRange, step: 5).frame(width: 110)
                Text("\(Int(settings.s.wpm)) wpm").monospacedDigit().frame(width: 62, alignment: .leading)
            }
            .help("Speed ceiling. Voice pacing can slow or pause, never exceed this (⌃⌥↑/↓)")

            HStack(spacing: 4) {
                Image(systemName: "textformat.size")
                Slider(value: $settings.s.appearance.fontSize, in: Appearance.fontRange, step: 1).frame(width: 90)
                Text("\(Int(settings.s.appearance.fontSize))").monospacedDigit().frame(width: 26)
            }
            .help("Type size (⌃⌥= / ⌃⌥-)")
        }
    }
}
