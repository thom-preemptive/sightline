// SPDX-License-Identifier: GPL-3.0-or-later
import AppKit
import SwiftUI

/// Owns the prompter panel: display choice, frame persistence, capture exclusion (D2–D4).
@MainActor
final class PrompterController: NSObject, NSWindowDelegate {
    private let settings: AppSettings
    private(set) var panel: PrompterPanel?
    private var restoring = false

    init(settings: AppSettings) {
        self.settings = settings
        super.init()
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.placeOnChosenScreen() }
        }
    }

    func show<V: View>(_ root: V) {
        if panel == nil {
            let p = PrompterPanel(rootView: root)
            p.delegate = self
            panel = p
            placeOnChosenScreen()
        }
        applyCaptureExclusion()
        panel?.orderFrontRegardless()
    }

    var isVisible: Bool { panel?.isVisible ?? false }

    func toggleVisible<V: View>(_ root: V) {
        if isVisible { panel?.orderOut(nil) } else { show(root) }
    }

    func applyCaptureExclusion() {
        panel?.sharingType = settings.s.excludeFromCapture ? .none : .readOnly
    }

    // MARK: Displays

    static func id(of screen: NSScreen) -> CGDirectDisplayID? {
        screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID
    }

    static var screens: [(id: CGDirectDisplayID, name: String, builtIn: Bool)] {
        NSScreen.screens.compactMap { s in
            id(of: s).map { ($0, s.localizedName, CGDisplayIsBuiltin($0) != 0) }
        }
    }

    /// Chosen display, else built-in, else main (D4).
    var chosenScreen: NSScreen? {
        let all = NSScreen.screens
        if let want = settings.s.displayID, let s = all.first(where: { Self.id(of: $0) == want }) { return s }
        return all.first { Self.id(of: $0).map { CGDisplayIsBuiltin($0) != 0 } ?? false } ?? NSScreen.main ?? all.first
    }

    func choose(displayID: CGDirectDisplayID) {
        settings.s.displayID = displayID
        placeOnChosenScreen()
    }

    func placeOnChosenScreen() {
        guard let panel, let screen = chosenScreen, let id = Self.id(of: screen) else { return }
        restoring = true
        defer { restoring = false }
        if var saved = settings.s.frames[String(id)]?.rect, screen.frame.intersects(saved) {
            // Frames saved by earlier builds could cover the menu bar; slide them down.
            saved.origin.y = min(saved.origin.y, PrompterPanel.topLimit(on: screen) - saved.height)
            panel.setFrame(saved, display: true)
        } else {
            panel.dock(on: screen)
        }
    }

    /// Re-center under the camera with default size.
    func resetFrame() {
        guard let panel, let screen = chosenScreen, let id = Self.id(of: screen) else { return }
        settings.s.frames[String(id)] = nil
        panel.dock(on: screen)
    }

    func persistCurrentFrame() { persistFrame() }

    private func persistFrame() {
        guard !restoring, let panel, let screen = panel.screen ?? chosenScreen, let id = Self.id(of: screen) else { return }
        settings.s.frames[String(id)] = CodableRect(panel.frame)
    }

    func windowDidMove(_ notification: Notification) { persistFrame() }
    func windowDidEndLiveResize(_ notification: Notification) { persistFrame() }
}
