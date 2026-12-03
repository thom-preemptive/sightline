// SPDX-License-Identifier: GPL-3.0-or-later
import AppKit
import Carbon.HIToolbox

enum HotKeyAction: String, Codable, CaseIterable, Identifiable, Sendable, CodingKeyRepresentable {
    case playPause, faster, slower, biggerText, smallerText, toggleMode, stepForward, stepBack, togglePrompter

    var id: String { rawValue }
    var label: String {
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

    /// ⌃⌥ + key: rarely claimed by other apps.
    static let defaults: [HotKeyAction: KeyCombo] = [
        .playPause: KeyCombo(keyCode: UInt32(kVK_Space), modifiers: [.control, .option], display: "Space"),
        .faster: KeyCombo(keyCode: UInt32(kVK_UpArrow), modifiers: [.control, .option], display: "↑"),
        .slower: KeyCombo(keyCode: UInt32(kVK_DownArrow), modifiers: [.control, .option], display: "↓"),
        .biggerText: KeyCombo(keyCode: UInt32(kVK_ANSI_Equal), modifiers: [.control, .option], display: "="),
        .smallerText: KeyCombo(keyCode: UInt32(kVK_ANSI_Minus), modifiers: [.control, .option], display: "-"),
        .toggleMode: KeyCombo(keyCode: UInt32(kVK_ANSI_M), modifiers: [.control, .option], display: "M"),
        .stepForward: KeyCombo(keyCode: UInt32(kVK_RightArrow), modifiers: [.control, .option], display: "→"),
        .stepBack: KeyCombo(keyCode: UInt32(kVK_LeftArrow), modifiers: [.control, .option], display: "←"),
        .togglePrompter: KeyCombo(keyCode: UInt32(kVK_ANSI_P), modifiers: [.control, .option], display: "P"),
    ]
}

struct KeyCombo: Codable, Hashable, Sendable {
    struct Mods: OptionSet, Codable, Hashable, Sendable {
        let rawValue: Int
        static let command = Mods(rawValue: 1 << 0)
        static let option = Mods(rawValue: 1 << 1)
        static let control = Mods(rawValue: 1 << 2)
        static let shift = Mods(rawValue: 1 << 3)

        init(rawValue: Int) { self.rawValue = rawValue }
        init(_ flags: NSEvent.ModifierFlags) {
            var m: Mods = []
            if flags.contains(.command) { m.insert(.command) }
            if flags.contains(.option) { m.insert(.option) }
            if flags.contains(.control) { m.insert(.control) }
            if flags.contains(.shift) { m.insert(.shift) }
            self = m
        }

        var carbon: UInt32 {
            var c = 0
            if contains(.command) { c |= cmdKey }
            if contains(.option) { c |= optionKey }
            if contains(.control) { c |= controlKey }
            if contains(.shift) { c |= shiftKey }
            return UInt32(c)
        }

        var symbols: String {
            (contains(.control) ? "⌃" : "") + (contains(.option) ? "⌥" : "") + (contains(.shift) ? "⇧" : "") + (contains(.command) ? "⌘" : "")
        }
    }

    var keyCode: UInt32
    var modifiers: Mods
    var display: String

    var label: String { modifiers.symbols + display }

    static func from(_ event: NSEvent) -> KeyCombo {
        let special: [Int: String] = [
            kVK_Space: "Space", kVK_UpArrow: "↑", kVK_DownArrow: "↓", kVK_LeftArrow: "←", kVK_RightArrow: "→",
            kVK_PageUp: "PgUp", kVK_PageDown: "PgDn", kVK_Return: "↩", kVK_Tab: "⇥", kVK_Escape: "⎋",
            kVK_Home: "Home", kVK_End: "End", kVK_F1: "F1", kVK_F2: "F2", kVK_F3: "F3", kVK_F4: "F4",
            kVK_F5: "F5", kVK_F6: "F6", kVK_F7: "F7", kVK_F8: "F8", kVK_F9: "F9", kVK_F10: "F10",
        ]
        let display = special[Int(event.keyCode)] ?? (event.charactersIgnoringModifiers ?? "?").uppercased()
        return KeyCombo(keyCode: UInt32(event.keyCode), modifiers: Mods(event.modifierFlags), display: display)
    }
}

/// System-wide hotkeys via Carbon `RegisterEventHotKey` (no Accessibility permission needed) (D10).
@MainActor
final class HotKeyCenter {
    private var refs: [EventHotKeyRef] = []
    private var handlers: [UInt32: () -> Void] = [:]
    private var eventHandler: EventHandlerRef?
    private var localMonitor: Any?
    private static let signature: OSType = 0x53474854 // 'SGHT'

    /// Register `bindings`; replaces any previous registration.
    func register(_ bindings: [HotKeyAction: KeyCombo], pedalGlobal: Bool, perform: @escaping (HotKeyAction) -> Void) {
        unregisterAll()
        installHandlerIfNeeded()
        var id: UInt32 = 1
        func add(_ combo: KeyCombo, _ action: @escaping () -> Void) {
            var ref: EventHotKeyRef?
            let hkID = EventHotKeyID(signature: Self.signature, id: id)
            if RegisterEventHotKey(combo.keyCode, combo.modifiers.carbon, hkID, GetApplicationEventTarget(), 0, &ref) == noErr, let ref {
                refs.append(ref)
                handlers[id] = action
            }
            id += 1
        }
        for (action, combo) in bindings { add(combo) { perform(action) } }
        if pedalGlobal {
            add(KeyCombo(keyCode: UInt32(kVK_PageDown), modifiers: [], display: "PgDn")) { perform(.stepForward) }
            add(KeyCombo(keyCode: UInt32(kVK_PageUp), modifiers: [], display: "PgUp")) { perform(.stepBack) }
        }
    }

    /// Clicker/pedal keys while Sightline is frontmost, except when typing in a text view.
    func installPedalMonitor(perform: @escaping (HotKeyAction) -> Void) {
        guard localMonitor == nil else { return }
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            guard event.modifierFlags.intersection([.command, .control, .option]).isEmpty else { return event }
            if NSApp.keyWindow?.firstResponder is NSTextView { return event }
            switch Int(event.keyCode) {
            case kVK_PageDown, kVK_RightArrow, kVK_DownArrow: perform(.stepForward); return nil
            case kVK_PageUp, kVK_LeftArrow, kVK_UpArrow: perform(.stepBack); return nil
            case kVK_Space where NSApp.keyWindow is PrompterPanel: perform(.playPause); return nil
            default: return event
            }
        }
    }

    private func unregisterAll() {
        refs.forEach { UnregisterEventHotKey($0) }
        refs = []
        handlers = [:]
    }

    private func installHandlerIfNeeded() {
        guard eventHandler == nil else { return }
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let me = Unmanaged.passUnretained(self).toOpaque()
        InstallEventHandler(GetApplicationEventTarget(), { _, event, userData in
            var hk = EventHotKeyID()
            GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                              nil, MemoryLayout<EventHotKeyID>.size, nil, &hk)
            let center = Unmanaged<HotKeyCenter>.fromOpaque(userData!).takeUnretainedValue()
            let id = hk.id
            MainActor.assumeIsolated { center.handlers[id]?() }
            return noErr
        }, 1, &spec, me, &eventHandler)
    }
}
