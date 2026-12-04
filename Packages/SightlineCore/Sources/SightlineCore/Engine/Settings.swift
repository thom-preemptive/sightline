// SPDX-License-Identifier: GPL-3.0-or-later
import Foundation
import Observation

public enum DisplayMode: String, Codable, CaseIterable, Identifiable, Sendable {
    case scroll, rsvp
    /// Preemptive Reading In Serial Motion (D42).
    case prism
    public var id: String { rawValue }
    public var label: String {
        switch self {
        case .scroll: "Scroll"
        case .rsvp: "RSVP"
        case .prism: "PRISM"
        }
    }
    /// RSVP and PRISM advance chunk by chunk at a fixed point; Scroll moves continuously.
    public var isSerial: Bool { self != .scroll }
    /// Next mode for ⌃⌥M.
    public var next: DisplayMode { let all = Self.allCases; return all[(all.firstIndex(of: self)! + 1) % all.count] }
}

/// Where the prompter strip sits when shown (D41). Hidden is a third, non-persisted step of the ⌃⌥P cycle.
public enum PrompterPlacement: String, Codable, CaseIterable, Sendable {
    /// Below the menu bar (and notch).
    case docked
    /// Flush with the screen's top edge, covering the menu bar.
    case top
}

public enum VoiceMode: String, Codable, CaseIterable, Identifiable, Sendable {
    /// Mic off, fixed speed.
    case manual
    /// Scroll only while speaking (voice-activity gate).
    case activity
    /// On-device speech recognition follows the script (D5).
    case follow
    public var id: String { rawValue }
    public var label: String {
        switch self {
        case .manual: "Manual"
        case .activity: "Voice Activity"
        case .follow: "Speech Follow"
        }
    }
}

/// Look of the prompter text (D12). Saved as named presets.
public struct Appearance: Codable, Hashable, Sendable {
    public var fontSize: Double = 34
    /// Text column width as a share of the strip width.
    public var lineWidth: Double = 0.85
    /// Reading line position from the top of the strip, 0…1.
    public var readingLine: Double = 1.0 / 3.0
    public var mirror = false
    public var dimReadText = true
    public var showReadingLine = true

    public static let fontRange = 14.0...140.0

    public init() {}
}

public struct Preset: Codable, Hashable, Identifiable, Sendable {
    public var id = UUID()
    public var name: String
    public var appearance: Appearance

    public init(id: UUID = UUID(), name: String, appearance: Appearance) {
        self.id = id
        self.name = name
        self.appearance = appearance
    }
}

/// User preferences, persisted to UserDefaults as one JSON blob.
@MainActor @Observable
public final class AppSettings {
    public struct Stored: Codable {
        public var appearance = Appearance()
        public var presets: [Preset] = []
        public var wpm: Double = 150
        public var mode: DisplayMode = .scroll
        public var voiceMode: VoiceMode = .follow
        public var rsvpMaxWords = 3
        public var rsvpTiming = RSVPTiming()
        public var excludeFromCapture = true
        public var placement: PrompterPlacement = .docked
        public var displayID: UInt32?
        /// Strip frame per display ID (string key for JSON).
        public var frames: [String: CodableRect] = [:]
        public var hotKeys: [HotKeyAction: KeyCombo] = HotKeyAction.defaults
        public var pedalKeysGlobal = false
        public var speechLocale: String?
        public var ai = AISettings()

        public init() {}
        // Tolerate older blobs missing newer keys.
        public init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            let d = Stored()
            appearance = (try? c.decode(Appearance.self, forKey: .appearance)) ?? d.appearance
            presets = (try? c.decode([Preset].self, forKey: .presets)) ?? d.presets
            wpm = (try? c.decode(Double.self, forKey: .wpm)) ?? d.wpm
            mode = (try? c.decode(DisplayMode.self, forKey: .mode)) ?? d.mode
            voiceMode = (try? c.decode(VoiceMode.self, forKey: .voiceMode)) ?? d.voiceMode
            rsvpMaxWords = (try? c.decode(Int.self, forKey: .rsvpMaxWords)) ?? d.rsvpMaxWords
            rsvpTiming = (try? c.decode(RSVPTiming.self, forKey: .rsvpTiming)) ?? d.rsvpTiming
            excludeFromCapture = (try? c.decode(Bool.self, forKey: .excludeFromCapture)) ?? d.excludeFromCapture
            placement = (try? c.decode(PrompterPlacement.self, forKey: .placement)) ?? d.placement
            displayID = try? c.decode(UInt32.self, forKey: .displayID)
            frames = (try? c.decode([String: CodableRect].self, forKey: .frames)) ?? d.frames
            hotKeys = (try? c.decode([HotKeyAction: KeyCombo].self, forKey: .hotKeys)) ?? d.hotKeys
            pedalKeysGlobal = (try? c.decode(Bool.self, forKey: .pedalKeysGlobal)) ?? d.pedalKeysGlobal
            speechLocale = try? c.decode(String.self, forKey: .speechLocale)
            ai = (try? c.decode(AISettings.self, forKey: .ai)) ?? d.ai
        }
    }

    public var s: Stored { didSet { save() } }

    public static let wpmRange = 60.0...400.0
    private let defaults: UserDefaults
    private static let key = "settings.v1"

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: Self.key), let stored = try? JSONDecoder().decode(Stored.self, from: data) {
            s = stored
        } else {
            s = Stored()
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(s) { defaults.set(data, forKey: Self.key) }
    }

    public func nudgeWPM(_ delta: Double) { s.wpm = min(Self.wpmRange.upperBound, max(Self.wpmRange.lowerBound, s.wpm + delta)) }
    public func nudgeFont(_ delta: Double) {
        s.appearance.fontSize = min(Appearance.fontRange.upperBound, max(Appearance.fontRange.lowerBound, s.appearance.fontSize + delta))
    }
}

public struct CodableRect: Codable, Hashable, Sendable {
    public var x, y, width, height: Double
    public init(_ r: CGRect) { x = r.origin.x; y = r.origin.y; width = r.width; height = r.height }
    public var rect: CGRect { CGRect(x: x, y: y, width: width, height: height) }
}
