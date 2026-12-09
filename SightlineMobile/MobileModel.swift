// SPDX-License-Identifier: GPL-3.0-or-later
import Observation
import SightlineCore
import SwiftUI
import UIKit

/// Wires the shared engine, settings and voice pacing for the iOS app (the counterpart of the
/// Mac `AppModel`, without windows, hotkeys, updates or telemetry).
@MainActor @Observable
final class MobileModel {
    let settings = AppSettings()
    let engine: PlaybackEngine
    let voice = VoiceEngine()
    let ai = MobileAI()

    init() {
        engine = PlaybackEngine(settings: settings)
        voice.onSignal = { [weak self] s in self?.engine.voice = s }
        voice.positionProvider = { [weak self] in self?.engine.wordIndex ?? 0 }
    }

    /// Loads the script for a prompter session, keeping the position when the text is unchanged.
    func load(_ text: String) {
        let script = Script.parse(text)
        let keep = script == engine.script
        engine.load(script, position: keep ? engine.position : 0)
        voice.updateScript(script)
        voice.resetAlignment()
    }

    func togglePlay() {
        if engine.isPlaying {
            engine.pause()
        } else {
            Task { await ensureVoiceRunning() }
            engine.resetStats()
            engine.play()
        }
    }

    func step(_ direction: Int) {
        engine.step(direction)
        voice.resetAlignment()
    }

    func setMode(_ m: DisplayMode) { engine.setMode(m) }

    func setVoiceMode(_ m: VoiceMode) {
        settings.s.voiceMode = m
        Task {
            voice.stop()
            if m != .manual, engine.isPlaying { await ensureVoiceRunning() }
        }
    }

    /// Prompter on screen: keep the display awake. Off screen: stop playback and the microphone.
    func prompterVisible(_ visible: Bool) {
        UIApplication.shared.isIdleTimerDisabled = visible
        if !visible {
            engine.pause()
            voice.stop()
        }
    }

    private func ensureVoiceRunning() async {
        let wantRecognition = settings.s.voiceMode == .follow
        switch settings.s.voiceMode {
        case .manual:
            if voice.isRunning { voice.stop() }
        default:
            if !voice.isRunning || voice.recognitionEnabled != wantRecognition {
                await voice.start(recognize: wantRecognition, localeID: settings.s.speechLocale)
            }
        }
    }

    var pacingIndicator: (color: Color, label: String) {
        PacingIndicator.make(voice: voice, voiceMode: settings.s.voiceMode, engine: engine)
    }
}
