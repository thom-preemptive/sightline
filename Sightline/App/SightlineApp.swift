// SPDX-License-Identifier: GPL-3.0-or-later
import SightlineCore
import AppKit
import SwiftUI

@main
struct SightlineApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Window("Sightline", id: "control") {
            ControlWindow().environment(appDelegate.model)
        }
        .defaultSize(width: 1180, height: 720)
        .commands { SightlineCommands(app: appDelegate.model) }

        Settings {
            SettingsView().environment(appDelegate.model)
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    @MainActor let model = AppModel()

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Unit tests use the app as host; don't touch the user's session or register hotkeys.
        guard ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil else { return }
        MainActor.assumeIsolated { model.launch() }
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        MainActor.assumeIsolated {
            let dirty = model.store.documents.filter(\.isDirty)
            guard !dirty.isEmpty else { return .terminateNow }
            let alert = NSAlert()
            alert.messageText = dirty.count == 1 ? "Save changes to “\(dirty[0].name)”?" : "Save changes to \(dirty.count) scripts?"
            alert.addButton(withTitle: "Save")
            alert.addButton(withTitle: "Cancel")
            alert.addButton(withTitle: "Don't Save")
            switch alert.runModal() {
            case .alertFirstButtonReturn: model.store.saveAll(); return .terminateNow
            case .alertSecondButtonReturn: return .terminateCancel
            default: return .terminateNow
            }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        guard ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil else { return }
        MainActor.assumeIsolated { model.terminate() }
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        MainActor.assumeIsolated { urls.forEach(model.store.open) }
    }
}

struct SightlineCommands: Commands {
    let app: AppModel

    var body: some Commands {
        CommandGroup(after: .appInfo) {
            if app.updater.isConfigured {
                Button("Check for Updates…") { app.updater.checkForUpdates() }
            }
        }
        CommandGroup(replacing: .newItem) {
            Button("New Script…") { app.store.createNew() }.keyboardShortcut("n")
            Button("Open…") { app.store.presentOpenPanel() }.keyboardShortcut("o")
        }
        CommandGroup(replacing: .saveItem) {
            Button("Save") { if let d = app.store.active { app.store.save(d) } }
                .keyboardShortcut("s")
            Button("Remove from Session") { if let d = app.store.active { app.store.confirmAndRemove(d) } }
                .keyboardShortcut("w")
            Button("Move to Trash…") { if let d = app.store.active { app.store.confirmAndTrash(d) } }
                .keyboardShortcut(.delete, modifiers: [.command])
        }
        CommandMenu("Prompter") {
            Button(app.engine.isPlaying ? "Pause" : "Play") { app.togglePlay() }
                .keyboardShortcut(.return, modifiers: [.command])
            Button("Back to Start") { app.seek(to: 0) }
            Divider()
            Button("Scroll Mode") { app.setMode(.scroll) }.keyboardShortcut("1")
            Button("RSVP Mode") { app.setMode(.rsvp) }.keyboardShortcut("2")
            Button("PRISM Mode") { app.setMode(.prism) }.keyboardShortcut("3")
            Divider()
            Button("Faster") { app.settings.nudgeWPM(10) }.keyboardShortcut("]")
            Button("Slower") { app.settings.nudgeWPM(-10) }.keyboardShortcut("[")
            Button("Bigger Text") { app.settings.nudgeFont(4) }.keyboardShortcut("+")
            Button("Smaller Text") { app.settings.nudgeFont(-4) }.keyboardShortcut("-")
            Divider()
            Picker("Voice Pacing", selection: Binding(get: { app.settings.s.voiceMode }, set: { app.setVoiceMode($0) })) {
                ForEach(VoiceMode.allCases) { Text($0.label).tag($0) }
            }
            Toggle("Mirror", isOn: Binding(get: { app.settings.s.appearance.mirror }, set: { app.settings.s.appearance.mirror = $0 }))
            Divider()
            Button("Cycle Prompter: Docked / Top / Hidden") { app.prompter.cyclePlacement(app.prompterRoot) }
                .keyboardShortcut("p", modifiers: [.command, .shift])
            Button("Re-center Under Camera") { app.prompter.resetFrame() }
            Divider()
            Button("Next Script") { app.store.select(offset: 1) }.keyboardShortcut("}")
            Button("Previous Script") { app.store.select(offset: -1) }.keyboardShortcut("{")
        }
    }
}
