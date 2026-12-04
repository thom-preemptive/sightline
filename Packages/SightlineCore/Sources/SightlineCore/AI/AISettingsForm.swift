// SPDX-License-Identifier: GPL-3.0-or-later
import SwiftUI

/// Settings → AI (D44–D47): provider, keys (Keychain only) and the prompt template library.
/// Shared by the Mac Settings window and the iOS settings sheet.
public struct AISettingsForm: View {
    @Bindable var settings: AppSettings

    public init(settings: AppSettings) { self.settings = settings }

    public var body: some View {
        Form {
            Section {
                Picker("Provider", selection: $settings.s.ai.provider) {
                    ForEach(AIProviderKind.allCases) { Text($0.label).tag($0) }
                }
                switch settings.s.ai.provider {
                case .apple:
                    if let msg = AppleIntelligenceClient.availabilityMessage {
                        Label(msg, systemImage: "exclamationmark.triangle").foregroundStyle(.orange)
                    } else {
                        Label("Ready. Runs on this device; nothing is sent anywhere.", systemImage: "checkmark.circle")
                            .foregroundStyle(.secondary)
                    }
                    Text("The on-device model works on a few paragraphs at a time, so long scripts are rewritten in parts.")
                        .font(.caption).foregroundStyle(.secondary)
                case .anthropic:
                    KeyField(provider: .anthropic, prompt: "sk-ant-…")
                    TextField("Model", text: $settings.s.ai.anthropicModel, prompt: Text(AISettings.defaultAnthropicModel))
                    Link("Get an API key at console.anthropic.com", destination: URL(string: "https://console.anthropic.com/settings/keys")!)
                        .font(.caption)
                case .openAI:
                    TextField("Endpoint", text: $settings.s.ai.openAIBaseURL, prompt: Text(AISettings.defaultOpenAIBaseURL))
                    TextField("Model", text: $settings.s.ai.openAIModel, prompt: Text("Model name"))
                    KeyField(provider: .openAI, prompt: "Not needed for local servers")
                    Text("Works with OpenAI, OpenRouter, and local servers such as Ollama (http://localhost:11434/v1) or LM Studio (http://localhost:1234/v1).")
                        .font(.caption).foregroundStyle(.secondary)
                }
            } header: {
                Text("Model")
            } footer: {
                Text("Script text is sent only when you press an AI button, and only to the provider chosen here. Chat subscriptions can't be connected; cloud providers need an API key, which is kept in your Keychain.")
            }
            TemplatesSection(settings: settings)
        }
        .formStyle(.grouped)
    }
}

private struct KeyField: View {
    let provider: AIProviderKind
    let prompt: String
    @State private var draft = ""
    @State private var hasKey = false
    @State private var error: String?

    var body: some View {
        LabeledContent("API key") {
            if hasKey {
                Text("Saved in Keychain").foregroundStyle(.secondary)
                Button("Remove") { AIKeychain.removeKey(for: provider); refresh() }
            } else {
                SecureField("API key", text: $draft, prompt: Text(prompt)).labelsHidden()
                Button("Save") {
                    do { try AIKeychain.setKey(draft.trimmingCharacters(in: .whitespacesAndNewlines), for: provider); draft = "" }
                    catch let e { error = e.localizedDescription }
                    refresh()
                }
                .disabled(draft.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .onAppear(perform: refresh)
        .onChange(of: provider) { refresh() }
        if let error { Text(error).font(.caption).foregroundStyle(.red) }
    }

    private func refresh() { hasKey = AIKeychain.key(for: provider) != nil }
}

private struct TemplatesSection: View {
    @Bindable var settings: AppSettings
    @State private var editingID: UUID?

    var body: some View {
        let lib = settings.s.ai.library
        let current = lib.templates.first { $0.id == (editingID ?? lib.selected?.id) }
        Section {
            Picker("Template", selection: Binding(get: { current?.id }, set: { editingID = $0 })) {
                ForEach(lib.templates) { t in
                    Text(t.isBuiltIn && lib.isModified(t) ? "\(t.name) (edited)" : t.name).tag(Optional(t.id))
                }
            }
            if let current {
                TextField("Name", text: Binding(
                    get: { current.name },
                    set: { var t = current; t.name = $0; settings.s.ai.library.update(t) }))
                VStack(alignment: .leading, spacing: 4) {
                    Text("Instruction")
                    TextEditor(text: Binding(
                        get: { current.instruction },
                        set: { var t = current; t.instruction = $0; settings.s.ai.library.update(t) }))
                        .font(.callout)
                        .frame(minHeight: 110)
                        .scrollContentBackground(.hidden)
                        .padding(4)
                        .background(.quaternary.opacity(0.4), in: .rect(cornerRadius: 6))
                }
            }
            HStack {
                Button("Add") { editingID = settings.s.ai.library.add().id }
                Button("Duplicate") { if let c = current { editingID = settings.s.ai.library.duplicate(c.id)?.id } }
                    .disabled(current == nil)
                Button("Delete", role: .destructive) {
                    if let c = current { settings.s.ai.library.delete(c.id); editingID = nil }
                }
                .disabled(current == nil || lib.templates.count <= 1)
                Spacer()
                if let c = current, c.isBuiltIn {
                    Button("Reset") { settings.s.ai.library.reset(c.id) }.disabled(!lib.isModified(c))
                }
                Button("Restore Built-ins") { settings.s.ai.library.restoreBuiltIns() }
            }
        } header: {
            Text("Prompt templates")
        } footer: {
            Text("The template chosen when you run AI assist is the instruction sent to the model. Every template keeps your Markdown and <!-- stage directions -->.")
        }
    }
}
