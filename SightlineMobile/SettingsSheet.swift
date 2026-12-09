// SPDX-License-Identifier: GPL-3.0-or-later
import SightlineCore
import SwiftUI

/// iOS settings: the shared text, preset and RSVP sections, voice pacing, and AI.
struct SettingsSheet: View {
    @Environment(MobileModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var settings = model.settings
        NavigationStack {
            Form {
                TextSettingsSection(settings: settings)
                PresetsSection(settings: settings)
                Section {
                    Picker("Voice pacing", selection: Binding(get: { settings.s.voiceMode }, set: { model.setVoiceMode($0) })) {
                        ForEach(VoiceMode.allCases) { Text($0.label).tag($0) }
                    }
                    TextField("Recognition locale (blank = system)", text: Binding(
                        get: { settings.s.speechLocale ?? "" },
                        set: { settings.s.speechLocale = $0.isEmpty ? nil : $0 }))
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } header: {
                    Text("Voice")
                } footer: {
                    Text("Speech Follow listens on-device and keeps the line you're reading at the reading line. Your speed setting is always the maximum. Locale examples: en-US, en-GB, de-DE. Audio and transcripts never leave this device and are never saved.")
                }
                RSVPSettingsSections(settings: settings, engine: model.engine)
                Section {
                    NavigationLink("AI Assist") { AISettingsForm(settings: settings).navigationTitle("AI Assist") }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
    }
}
