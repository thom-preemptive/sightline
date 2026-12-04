// SPDX-License-Identifier: GPL-3.0-or-later
import SightlineCore
import AppKit
import SwiftUI

/// Owns the prompter panel: display choice, frame persistence, capture exclusion (D2–D4).
@MainActor
final class PrompterController: NSObject, NSWindowDelegate {
    private let settings: AppSettings
    private(set) var panel: PrompterPanel?
    private var restoring = false
    /// Space to keep clear at the top of the strip (the notch, in Top placement on notch displays).
    var onTopInsetChange: ((CGFloat) -> Void)?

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

    /// ⌃⌥P (D41): Docked → Top edge → Hidden → Docked.
    func cyclePlacement<V: View>(_ root: V) {
        if !isVisible {
            settings.s.placement = .docked
            show(root)
            placeOnChosenScreen()
        } else if settings.s.placement == .docked {
            settings.s.placement = .top
            placeOnChosenScreen()
        } else {
            panel?.orderOut(nil)
            settings.s.placement = .docked
        }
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

    /// Saved frames are kept per display and per placement (D41).
    private func frameKey(_ id: CGDirectDisplayID, _ placement: PrompterPlacement) -> String {
        placement == .docked ? String(id) : "\(id).\(placement.rawValue)"
    }

    func placeOnChosenScreen() {
        guard let panel, let screen = chosenScreen, let id = Self.id(of: screen) else { return }
        restoring = true
        defer { restoring = false }
        let placement = settings.s.placement
        if var saved = settings.s.frames[frameKey(id, placement)]?.rect, screen.frame.intersects(saved) {
            // Keep the top edge where the placement puts it (older saved frames could cover the menu bar).
            saved.origin.y = PrompterPanel.top(for: placement, on: screen) - saved.height
            panel.setFrame(saved, display: true)
        } else {
            panel.dock(on: screen, placement: placement)
        }
        onTopInsetChange?(placement == .top ? PrompterPanel.notchHeight(on: screen) : 0)
    }

    /// Re-center under the camera with default size.
    func resetFrame() {
        guard let panel, let screen = chosenScreen, let id = Self.id(of: screen) else { return }
        settings.s.frames[frameKey(id, settings.s.placement)] = nil
        restoring = true
        panel.dock(on: screen, placement: settings.s.placement)
        restoring = false
    }

    func persistCurrentFrame() { persistFrame() }

    private func persistFrame() {
        guard !restoring, let panel, let screen = panel.screen ?? chosenScreen, let id = Self.id(of: screen) else { return }
        settings.s.frames[frameKey(id, settings.s.placement)] = CodableRect(panel.frame)
    }

    func windowDidMove(_ notification: Notification) { persistFrame() }
    func windowDidEndLiveResize(_ notification: Notification) { persistFrame() }
}
