// SPDX-License-Identifier: GPL-3.0-or-later
import SwiftUI

/// Settings sections shared by the Mac Settings window and the iOS settings sheet.

/// Type size, line width, reading line, markers, dimming and mirror.
public struct TextSettingsSection: View {
    @Bindable var settings: AppSettings
    public init(settings: AppSettings) { self.settings = settings }

    public var body: some View {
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
    }
}

/// Saved appearance presets: apply, delete, save the current look.
public struct PresetsSection: View {
    @Bindable var settings: AppSettings
    @State private var newPresetName = ""
    public init(settings: AppSettings) { self.settings = settings }

    public var body: some View {
        Section("Presets") {
            ForEach(settings.s.presets) { preset in
                HStack {
                    Text(preset.name)
                    Spacer()
                    Button("Apply") { settings.s.appearance = preset.appearance }
                    Button(role: .destructive) { settings.s.presets.removeAll { $0.id == preset.id } } label: { Image(systemName: "trash") }
                        .buttonStyle(.borderless)
                        .accessibilityLabel("Delete \(preset.name)")
                }
                // iOS form rows fire every bordered button on a row tap; borderless keeps them separate.
                #if os(iOS)
                .buttonStyle(.borderless)
                #endif
            }
            HStack {
                TextField("Preset name", text: $newPresetName)
                Button("Save Current") {
                    settings.s.presets.append(Preset(name: newPresetName, appearance: settings.s.appearance))
                    newPresetName = ""
                }
                #if os(iOS)
                .buttonStyle(.borderless)
                #endif
                .disabled(newPresetName.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
    }
}

/// RSVP words per flash and timing. Rebuilds the engine's chunks when they change.
public struct RSVPSettingsSections: View {
    @Bindable var settings: AppSettings
    let engine: PlaybackEngine
    public init(settings: AppSettings, engine: PlaybackEngine) { self.settings = settings; self.engine = engine }

    public var body: some View {
        Section {
            Picker("Words per flash", selection: $settings.s.rsvpMaxWords) {
                Text("1 (classic)").tag(1)
                Text("Up to 2").tag(2)
                Text("Up to 3 (best for reading aloud)").tag(3)
            }
        } header: {
            Text("RSVP & PRISM")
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
        .onChange(of: settings.s.rsvpMaxWords) { engine.rebuildChunks() }
        .onChange(of: settings.s.rsvpTiming) { engine.rebuildChunks() }
    }
}
