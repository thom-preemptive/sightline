// SPDX-License-Identifier: GPL-3.0-or-later
import SightlineCore
import AppKit
import Observation
import QuartzCore
import SwiftUI

/// Composition root: wires documents, engine, voice, hotkeys, telemetry and the prompter.
@MainActor @Observable
final class AppModel {
    let settings: AppSettings
    let store = DocumentStore()
    let engine: PlaybackEngine
    let voice = VoiceEngine()
    let telemetry = TelemetryCenter()
    let ai = AIAssistant()
    @ObservationIgnored let updater = Updater()
    @ObservationIgnored let prompter: PrompterController
    @ObservationIgnored private let hotKeys = HotKeyCenter()
    @ObservationIgnored private var reparseTask: Task<Void, Never>?
    @ObservationIgnored private var sessionStart: CFTimeInterval?
    @ObservationIgnored private var saveSessionTask: Task<Void, Never>?

    /// Requested editor line selection (jump-to-line, D9).
    var editorJump: EditorJump?
    var showConsent = false
    /// Black band at the top of the strip that keeps text out from behind the notch (D64).
    var prompterTopInset: CGFloat = 0

    init() {
        settings = AppSettings()
        engine = PlaybackEngine(settings: settings)
        prompter = PrompterController(settings: settings)

        store.onActiveChange = { [weak self] in self?.activeDocumentChanged() }
        store.onTextChange = { [weak self] doc in self?.textChanged(doc) }
        voice.onSignal = { [weak self] s in self?.engine.voice = s }
        voice.positionProvider = { [weak self] in self?.engine.wordIndex ?? 0 }
        // Only the provider type, scope and outcome; never prompts or script text (D68).
        ai.onFinish = { [weak self] provider, scope, outcome in
            self?.telemetry.track("ai_rewrite", [
                "provider": .label(provider.rawValue), "scope": .label(scope.rawValue), "outcome": .label(outcome),
            ])
        }
        prompter.onTopInsetChange = { [weak self] inset in
            if self?.prompterTopInset != inset { self?.prompterTopInset = inset }
        }
    }

    func launch() {
        let t0 = CACurrentMediaTime()
        if !NSEvent.modifierFlags.contains(.shift) { store.restoreSession() }   // Shift = fresh start (D20)
        activeDocumentChanged()
        prompter.show(prompterRoot)
        registerHotKeys()
        hotKeys.installPedalMonitor { [weak self] in self?.perform($0) }
        showConsent = telemetry.consent == .undecided && telemetry.isAvailable
        // Test/demo hook: `open Sightline.app --args -SightlineAutoplay YES`
        if UserDefaults.standard.bool(forKey: "SightlineAutoplay") {
            Task { try? await Task.sleep(for: .seconds(1)); self.togglePlay() }
        }
        telemetry.track("app_launched", [
            "launchMs": .int(Int((CACurrentMediaTime() - t0) * 1000)),
            "documents": .int(store.documents.count),
        ])
    }

    func terminate() {
        persistPosition()
        store.saveSession()
        endSessionTelemetry()
    }

    var prompterRoot: some View { PrompterRootView().environment(self) }

    // MARK: Documents ↔ engine

    private func activeDocumentChanged() {
        reparseTask?.cancel()
        persistPosition(of: lastActive)
        lastActive = store.active
        engine.pause()
        let script = Script.parse(store.active?.text ?? "")
        engine.load(script, position: store.active?.position ?? 0)
        voice.updateScript(script)
        voice.resetAlignment()
        scheduleSessionSave()
    }
    @ObservationIgnored private weak var lastActive: ScriptDocument?

    /// Live edit → reparse (debounced) keeping the reading position (D9).
    private func textChanged(_ doc: ScriptDocument) {
        guard doc.id == store.activeID else { return }
        reparseTask?.cancel()
        reparseTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(120))
            guard !Task.isCancelled, let self else { return }
            let script = Script.parse(doc.text)
            self.engine.load(script)
            self.voice.updateScript(script)
        }
    }

    private func persistPosition(of doc: ScriptDocument? = nil) {
        (doc ?? store.active)?.position = engine.position
    }

    private func scheduleSessionSave() {
        saveSessionTask?.cancel()
        saveSessionTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled else { return }
            self?.persistPosition()
            self?.store.saveSession()
        }
    }

    // MARK: Transport

    func togglePlay() {
        if engine.isPlaying {
            engine.pause()
            endSessionTelemetry()
            scheduleSessionSave()
        } else {
            Task { await ensureVoiceRunning() }
            engine.resetStats()
            sessionStart = CACurrentMediaTime()
            telemetry.track("session_started", ["mode": .label(settings.s.mode.rawValue), "voice": .label(settings.s.voiceMode.rawValue)])
            engine.play()
        }
    }

    func setMode(_ m: DisplayMode) {
        engine.setMode(m)
        telemetry.track("mode_switched", ["to": .label(m.rawValue)])
    }

    func setVoiceMode(_ m: VoiceMode) {
        settings.s.voiceMode = m
        Task { await restartVoice() }
    }

    func seek(to index: Double) {
        engine.seek(to: index)
        voice.resetAlignment()
    }

    func ensureVoiceRunning() async {
        let wantRecognition = settings.s.voiceMode == .follow
        switch settings.s.voiceMode {
        case .manual: if voice.isRunning { voice.stop() }
        default:
            if !voice.isRunning || voice.recognitionEnabled != wantRecognition {
                await voice.start(recognize: wantRecognition, localeID: settings.s.speechLocale)
            }
        }
    }

    func restartVoice() async {
        voice.stop()
        if settings.s.voiceMode != .manual { await ensureVoiceRunning() }
    }

    private func endSessionTelemetry() {
        guard let start = sessionStart else { return }
        sessionStart = nil
        let e = engine
        var latency: [String: TelemetryValue] = [:]
        if let ms = voice.drainMeanLatency() { latency["recognitionLatencyMs"] = .int(Int(ms * 1000)) }
        telemetry.track("session_ended", latency.merging([
            "durationSec": .int(Int(CACurrentMediaTime() - start)),
            "mode": .label(settings.s.mode.rawValue),
            "voice": .label(settings.s.voiceMode.rawValue),
            "wpm": .int(Int(settings.s.wpm)),
            "trackedShare": .double(e.playedSeconds > 0 ? e.trackedSeconds / e.playedSeconds : 0),
            "syncLosses": .int(e.syncLosses),
            "resyncJumps": .int(e.resyncJumps),
            "frameDropShare": .double(e.frames > 0 ? Double(e.frameDrops) / Double(e.frames) : 0),
        ]) { $1 })
    }

    // MARK: Hotkeys (D10)

    func registerHotKeys() {
        hotKeys.register(settings.s.hotKeys, pedalGlobal: settings.s.pedalKeysGlobal) { [weak self] in self?.perform($0) }
    }

    func perform(_ action: HotKeyAction) {
        switch action {
        case .playPause: togglePlay()
        case .faster: settings.nudgeWPM(10)
        case .slower: settings.nudgeWPM(-10)
        case .biggerText: settings.nudgeFont(4)
        case .smallerText: settings.nudgeFont(-4)
        case .toggleMode: setMode(engine.mode.next)
        case .stepForward: engine.step(1); voice.resetAlignment()
        case .stepBack: engine.step(-1); voice.resetAlignment()
        case .togglePrompter: prompter.cyclePlacement(prompterRoot)
        }
    }

    // MARK: Editor jump (D9)

    func jumpEditorToCurrentLine() {
        guard store.active != nil, !engine.isPlaying else { return }
        let words = engine.script.words
        guard !words.isEmpty else { return }
        editorJump = EditorJump(line: words[engine.wordIndex].line)
        NSApp.activate()
        NSApp.windows.first { $0.identifier?.rawValue == "control" || $0.title == "Sightline" }?.makeKeyAndOrderFront(nil)
    }

    // MARK: Status

    var pacingIndicator: (Color, String) {
        switch voice.status {
        case .failed: return (.orange, "Voice error")
        case .starting: return (.yellow, "Starting mic…")
        default: break
        }
        switch settings.s.voiceMode {
        case .manual: return (.gray, "Manual")
        case .activity: return (voice.isSpeaking ? .green : .gray, "Voice activity")
        case .follow:
            switch engine.pacingState {
            case .tracking: return (.green, "Following")
            case .waiting: return (.blue, "Waiting for you")
            case .gate: return (voice.isSpeaking ? .yellow : .gray, engine.voice.spokenIndex == nil ? "Listening" : "Re-finding place")
            case .manual: return (.gray, "Manual")
            }
        }
    }
}
