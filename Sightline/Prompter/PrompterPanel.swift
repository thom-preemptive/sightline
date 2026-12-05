// SPDX-License-Identifier: GPL-3.0-or-later
import AppKit
import SwiftUI

/// Borderless, always-on-top strip docked under the camera (DECISIONS D2–D4).
final class PrompterPanel: NSPanel {
    init<Content: View>(rootView: Content) {
        super.init(
            contentRect: .zero,
            styleMask: [.borderless, .nonactivatingPanel, .resizable],
            backing: .buffered,
            defer: false
        )
        isFloatingPanel = true
        // Above the menu bar so the strip can sit right under the notch/camera.
        level = .statusBar
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        // D3: hidden from screen capture by default.
        // VERIFY on macOS 26+: ScreenCaptureKit-based capture may not honor sharingType (see tasks/todo.md).
        sharingType = .none
        backgroundColor = .black
        isOpaque = true
        hasShadow = false
        isMovableByWindowBackground = true
        minSize = NSSize(width: 240, height: 60)
        contentView = NSHostingView(rootView: rootView)
    }

    override var canBecomeKey: Bool { true }

    /// Centers the strip horizontally, flush below the menu bar and notch (camera housing) on `screen`.
    func dock(on screen: NSScreen, widthFraction: CGFloat = 0.5, height: CGFloat = 180) {
        let full = screen.frame
        let width = (full.width * widthFraction).rounded()
        let top = Self.topLimit(on: screen)
        setFrame(NSRect(x: full.midX - width / 2, y: top - height, width: width, height: height), display: true)
    }

    /// Highest y the strip may reach: below the menu bar (and the notch, which sits inside it),
    /// so the menu bar stays usable while the prompter is up.
    static func topLimit(on screen: NSScreen) -> CGFloat {
        min(screen.frame.maxY - screen.safeAreaInsets.top, screen.visibleFrame.maxY)
    }
}
