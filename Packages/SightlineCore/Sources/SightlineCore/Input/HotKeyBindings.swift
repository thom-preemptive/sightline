// SPDX-License-Identifier: GPL-3.0-or-later
import Foundation

/// Actions that can be bound to a key (D10). Bindings are stored in settings, so the type lives
/// in core; registering them with the system is platform code.
public enum HotKeyAction: String, Codable, CaseIterable, Identifiable, Sendable, CodingKeyRepresentable {
    case playPause, faster, slower, biggerText, smallerText, toggleMode, stepForward, stepBack, togglePrompter

    public var id: String { rawValue }
    public var label: String {
        switch self {
        case .playPause: "Play / Pause"
        case .faster: "Faster"
        case .slower: "Slower"
        case .biggerText: "Bigger Text"
        case .smallerText: "Smaller Text"
        case .toggleMode: "Switch Scroll / RSVP / PRISM"
        case .stepForward: "Next Paragraph"
        case .stepBack: "Previous Paragraph"
        case .togglePrompter: "Prompter: Docked / Top / Hidden"
        }
    }

    /// ⌃⌥ + key: rarely claimed by other apps. Key codes are macOS virtual key codes (Carbon kVK_*).
    public static let defaults: [HotKeyAction: KeyCombo] = [
        .playPause: KeyCombo(keyCode: 49, modifiers: [.control, .option], display: "Space"),
        .faster: KeyCombo(keyCode: 126, modifiers: [.control, .option], display: "↑"),
        .slower: KeyCombo(keyCode: 125, modifiers: [.control, .option], display: "↓"),
        .biggerText: KeyCombo(keyCode: 24, modifiers: [.control, .option], display: "="),
        .smallerText: KeyCombo(keyCode: 27, modifiers: [.control, .option], display: "-"),
        .toggleMode: KeyCombo(keyCode: 46, modifiers: [.control, .option], display: "M"),
        .stepForward: KeyCombo(keyCode: 124, modifiers: [.control, .option], display: "→"),
        .stepBack: KeyCombo(keyCode: 123, modifiers: [.control, .option], display: "←"),
        .togglePrompter: KeyCombo(keyCode: 35, modifiers: [.control, .option], display: "P"),
    ]
}

public struct KeyCombo: Codable, Hashable, Sendable {
    public struct Mods: OptionSet, Codable, Hashable, Sendable {
        public let rawValue: Int
        public static let command = Mods(rawValue: 1 << 0)
        public static let option = Mods(rawValue: 1 << 1)
        public static let control = Mods(rawValue: 1 << 2)
        public static let shift = Mods(rawValue: 1 << 3)

        public init(rawValue: Int) { self.rawValue = rawValue }

        public var symbols: String {
            (contains(.control) ? "⌃" : "") + (contains(.option) ? "⌥" : "") + (contains(.shift) ? "⇧" : "") + (contains(.command) ? "⌘" : "")
        }
    }

    public var keyCode: UInt32
    public var modifiers: Mods
    public var display: String

    public init(keyCode: UInt32, modifiers: Mods, display: String) {
        self.keyCode = keyCode
        self.modifiers = modifiers
        self.display = display
    }

    public var label: String { modifiers.symbols + display }
}
