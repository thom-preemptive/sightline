// SPDX-License-Identifier: GPL-3.0-or-later
import AppKit
import SwiftUI

@main
struct SightlineApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        // Control/editor window (D9). Placeholder until the editor milestone.
        Window("Sightline", id: "control") {
            Text("Sightline control window — editor coming in milestone 5.")
                .frame(minWidth: 480, minHeight: 320)
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var prompter: PrompterPanel?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let panel = PrompterPanel(rootView: PrompterView())
        // D4 default: built-in display (falls back to main screen).
        let builtIn = NSScreen.screens.first { $0.localizedName.localizedCaseInsensitiveContains("built-in") }
        panel.dock(on: builtIn ?? NSScreen.main ?? NSScreen.screens[0])
        panel.orderFrontRegardless()
        prompter = panel
    }
}
