// SPDX-License-Identifier: GPL-3.0-or-later
import SightlineCore
import SwiftUI

struct SettingsView: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        TabView {
            Tab("Prompter", systemImage: "rectangle.topthird.inset.filled") { PrompterSettings() }
            Tab("RSVP & PRISM", systemImage: "eye") { RSVPSettings() }
            Tab("Voice", systemImage: "waveform") { VoiceSettings() }
            Tab("Hotkeys", systemImage: "keyboard") { HotKeySettings() }
            Tab("AI", systemImage: "sparkles") { AISettingsForm(settings: app.settings) }
            Tab("Privacy", systemImage: "hand.raised") { PrivacySettings() }
        }
        .frame(width: 620, height: 560)
    }
}

private struct PrompterSettings: View {
    @Environment(AppModel.self) private var app
    @State private var newPresetName = ""

    var body: some View {
        @Bindable var settings = app.settings
        Form {
            Section("Text") {
                LabeledContent("Type size") {
                    Slider(value: $settings.s.appearance.fontSize, in: Appearance.fontRange, step: 1)
                    Text("\(Int(settings.s.appearance.fontSize)) pt").monospacedDigit().frame(width: 48)
                }
                LabeledContent("Line width") {
                    Slider(value: $settings.s.appearance.lineWidth, in: 0.3...1)
                    Text("\(Int(settings.s.appearance.lineWidth * 100))%").monospacedDigit().frame(width: 48)
                }
                LabeledContent("Reading line") {
                    Slider(value: $settings.s.appearance.readingLine, in: 0.1...0.9)
                    Text("\(Int(settings.s.appearance.readingLine * 100))%").monospacedDigit().frame(width: 48)
                }
                Toggle("Show reading-line markers", isOn: $settings.s.appearance.showReadingLine)
                Toggle("Dim text already read", isOn: $settings.s.appearance.dimReadText)
                Toggle("Mirror (for beam-splitter glass)", isOn: $settings.s.appearance.mirror)
            }
            Section("Presets") {
                ForEach(settings.s.presets) { preset in
                    HStack {
                        Text(preset.name)
                        Spacer()
                        Button("Apply") { settings.s.appearance = preset.appearance }
                        Button(role: .destructive) { settings.s.presets.removeAll { $0.id == preset.id } } label: { Image(systemName: "trash") }
                            .buttonStyle(.borderless)
                    }
                }
                HStack {
                    TextField("Preset name", text: $newPresetName)
                    Button("Save Current") {
                        settings.s.presets.append(Preset(name: newPresetName, appearance: settings.s.appearance))
                        newPresetName = ""
                    }
                    .disabled(newPresetName.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            Section("Window") {
                Picker("Display", selection: Binding(
                    get: { app.prompter.chosenScreen.flatMap(PrompterController.id(of:)) ?? 0 },
                    set: { app.prompter.choose(displayID: $0) })) {
                    ForEach(PrompterController.screens, id: \.id) { s in
                        Text(s.builtIn ? "\(s.name) (built-in)" : s.name).tag(s.id)
                    }
                }
                Toggle("Hide prompter from screen sharing and recordings", isOn: $settings.s.excludeFromCapture)
                    .onChange(of: settings.s.excludeFromCapture) { app.prompter.applyCaptureExclusion() }
                Button("Re-center Under Camera") { app.prompter.resetFrame() }
            }
        }
        .formStyle(.grouped)
    }
}

private struct RSVPSettings: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        @Bindable var settings = app.settings
        Form {
            Section {
                Picker("Words per flash", selection: $settings.s.rsvpMaxWords) {
                    Text("1 (classic)").tag(1)
                    Text("Up to 2").tag(2)
                    Text("Up to 3 (best for reading aloud)").tag(3)
                }
            } footer: {
                Text("RSVP only; PRISM always centers one word with its neighbours either side. Phrases never cross punctuation. The red letter is the Optimal Recognition Point, pinned at a fixed spot so your eyes never move. Timing applies to both.")
            }
            Section("Timing (advanced)") {
                Stepper(value: $settings.s.rsvpTiming.commaMultiplier, in: 1...3, step: 0.1) {
                    LabeledContent("Pause after comma", value: String(format: "×%.1f", settings.s.rsvpTiming.commaMultiplier))
                }
                Stepper(value: $settings.s.rsvpTiming.sentenceMultiplier, in: 1...4, step: 0.1) {
                    LabeledContent("Pause after sentence", value: String(format: "×%.1f", settings.s.rsvpTiming.sentenceMultiplier))
                }
                Stepper(value: $settings.s.rsvpTiming.beatUnits, in: 0...5, step: 0.5) {
                    LabeledContent("Paragraph beat", value: String(format: "%.1f words", settings.s.rsvpTiming.beatUnits))
                }
                Button("Reset Timing") { settings.s.rsvpTiming = RSVPTiming() }
            }
        }
        .formStyle(.grouped)
        .onChange(of: settings.s.rsvpMaxWords) { app.engine.rebuildChunks() }
        .onChange(of: settings.s.rsvpTiming) { app.engine.rebuildChunks() }
    }
}

private struct VoiceSettings: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        @Bindable var settings = app.settings
        Form {
            Section {
                Picker("Voice pacing", selection: Binding(get: { settings.s.voiceMode }, set: { app.setVoiceMode($0) })) {
                    ForEach(VoiceMode.allCases) { Text($0.label).tag($0) }
                }
                .pickerStyle(.radioGroup)
            } footer: {
                Text("Speech Follow listens on-device and keeps the line you're reading at the reading line. If it loses your place it scrolls only while you speak until it finds you again. Your speed setting is always the maximum.")
            }
            Section("Recognition language") {
                TextField("Locale (blank = system)", text: Binding(get: { settings.s.speechLocale ?? "" }, set: { settings.s.speechLocale = $0.isEmpty ? nil : $0 }))
                Text("For example en-US, en-GB, de-DE. The speech model downloads once and runs offline.")
                    .font(.caption).foregroundStyle(.secondary)
                Button("Restart Microphone") { Task { await app.restartVoice() } }
            }
            Section("Privacy") {
                Label("Audio and transcripts never leave this Mac and are never saved.", systemImage: "lock.shield")
            }
        }
        .formStyle(.grouped)
    }
}

private struct HotKeySettings: View {
    @Environment(AppModel.self) private var app
    @State private var recording: HotKeyAction?
    @State private var monitor: Any?

    var body: some View {
        @Bindable var settings = app.settings
        Form {
            Section {
                ForEach(HotKeyAction.allCases) { action in
                    LabeledContent(action.label) {
                        Button(recording == action ? "Press keys…" : (settings.s.hotKeys[action]?.label ?? "None")) {
                            startRecording(action)
                        }
                        .frame(minWidth: 110)
                        Button { settings.s.hotKeys[action] = nil; app.registerHotKeys() } label: { Image(systemName: "xmark.circle") }
                            .buttonStyle(.borderless)
                    }
                }
                Button("Restore Defaults") { settings.s.hotKeys = HotKeyAction.defaults; app.registerHotKeys() }
            } footer: {
                Text("Hotkeys work in any app. Include ⌃, ⌥ or ⌘ so they don't clash with typing.")
            }
            Section {
                Toggle("Clicker/pedal keys work even when Sightline isn't frontmost", isOn: $settings.s.pedalKeysGlobal)
                    .onChange(of: settings.s.pedalKeysGlobal) { app.registerHotKeys() }
            } footer: {
                Text("Page Up/Down and arrow keys always work while Sightline is frontmost. Turning this on claims Page Up/Down system-wide.")
            }
        }
        .formStyle(.grouped)
        .onDisappear(perform: stopRecording)
    }

    private func startRecording(_ action: HotKeyAction) {
        stopRecording()
        recording = action
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if event.keyCode == 53 { stopRecording(); return nil }   // Esc cancels
            let combo = KeyCombo.from(event)
            guard !combo.modifiers.isEmpty else { NSSound.beep(); return nil }
            app.settings.s.hotKeys[action] = combo
            app.registerHotKeys()
            stopRecording()
            return nil
        }
    }

    private func stopRecording() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        recording = nil
    }
}

private struct PrivacySettings: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        let t = app.telemetry
        Form {
            Section {
                Toggle("Share anonymous usage data", isOn: Binding(get: { t.consent == .granted }, set: { t.setConsent($0) }))
                    .disabled(!t.isAvailable)
                if !t.isAvailable {
                    Text("This build has no telemetry destination configured, so nothing can be sent.")
                        .font(.caption).foregroundStyle(.secondary)
                }
                LabeledContent("Anonymous install ID") {
                    Text(t.installID.prefix(8) + "…").monospaced()
                    Button("Reset") { t.resetInstallID() }
                }
            } footer: {
                Text("Sent: app version, features used, speech-follow tracking quality, performance and crash counts. Never sent: audio, transcripts, script text, file names or paths.")
            }
            Section("Sent events (\(t.log.count))") {
                if t.log.isEmpty {
                    Text("Nothing has been sent.").foregroundStyle(.secondary)
                } else {
                    ForEach(t.log.prefix(100)) { e in
                        VStack(alignment: .leading, spacing: 2) {
                            HStack {
                                Text(e.name).bold()
                                Spacer()
                                Text(e.date, style: .relative).foregroundStyle(.secondary).font(.caption)
                            }
                            Text(e.props.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: "  "))
                                .font(.caption.monospaced()).foregroundStyle(.secondary)
                        }
                    }
                    Button("Clear Log") { t.clearLog() }
                }
            }
        }
        .formStyle(.grouped)
    }
}

struct TelemetryConsentView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Help improve Sightline?", systemImage: "chart.bar.xaxis").font(.title2.bold())
            Text("Sightline can send anonymous usage data so we can see which features work and how well speech-follow keeps your place.")
            VStack(alignment: .leading, spacing: 6) {
                Label("Version, features used, tracking quality, performance, crash counts", systemImage: "checkmark.circle").foregroundStyle(.green)
                Label("Never your voice, transcripts, script text, or file names", systemImage: "xmark.circle").foregroundStyle(.red)
            }
            .font(.callout)
            Text("It's off unless you turn it on. You can change your mind and see everything that was sent in Settings › Privacy.")
                .font(.callout).foregroundStyle(.secondary)
            HStack {
                Spacer()
                Button("No Thanks") { app.telemetry.setConsent(false); dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("Share Anonymous Data") { app.telemetry.setConsent(true); dismiss() }
            }
        }
        .padding(24)
        .frame(width: 460)
    }
}
