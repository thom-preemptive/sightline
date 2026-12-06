// SPDX-License-Identifier: GPL-3.0-or-later
import Foundation
import Observation

enum DisplayMode: String, Codable, CaseIterable, Identifiable, Sendable {
    case scroll, rsvp
    /// Preemptive Reading In Serial Motion (D65).
    case prism
    var id: String { rawValue }
    var label: String {
        switch self {
        case .scroll: "Scroll"
        case .rsvp: "RSVP"
        case .prism: "PRISM"
        }
    }
    /// RSVP and PRISM advance chunk by chunk at a fixed point; Scroll moves continuously.
    var isSerial: Bool { self != .scroll }
    /// Next mode for ⌃⌥M.
    var next: DisplayMode { let all = Self.allCases; return all[(all.firstIndex(of: self)! + 1) % all.count] }
}

/// Where the prompter strip sits when shown (D64). Hidden is a third, non-persisted step of the ⌃⌥P cycle.
enum PrompterPlacement: String, Codable, CaseIterable, Sendable {
    /// Below the menu bar (and notch).
    case docked
    /// Flush with the screen's top edge, covering the menu bar.
    case top
}

enum VoiceMode: String, Codable, CaseIterable, Identifiable, Sendable {
    /// Mic off, fixed speed.
    case manual
    /// Scroll only while speaking (voice-activity gate).
    case activity
    /// On-device speech recognition follows the script (D5).
    case follow
    var id: String { rawValue }
    var label: String {
        switch self {
        case .manual: "Manual"
        case .activity: "Voice Activity"
        case .follow: "Speech Follow"
        }
    }
}

/// Look of the prompter text (D12). Saved as named presets.
struct Appearance: Codable, Hashable, Sendable {
    var fontSize: Double = 34
    /// Text column width as a share of the strip width.
    var lineWidth: Double = 0.85
    /// Reading line position from the top of the strip, 0…1.
    var readingLine: Double = 1.0 / 3.0
    var mirror = false
    var dimReadText = true
    var showReadingLine = true

    static let fontRange = 14.0...140.0
}

struct Preset: Codable, Hashable, Identifiable, Sendable {
    var id = UUID()
    var name: String
    var appearance: Appearance
}

/// User preferences, persisted to UserDefaults as one JSON blob.
@MainActor @Observable
final class AppSettings {
    struct Stored: Codable {
        var appearance = Appearance()
        var presets: [Preset] = []
        var wpm: Double = 150
        var mode: DisplayMode = .scroll
        var voiceMode: VoiceMode = .follow
        var rsvpMaxWords = 3
        var rsvpTiming = RSVPTiming()
        var excludeFromCapture = true
        var placement: PrompterPlacement = .docked
        var displayID: UInt32?
        /// Strip frame per display ID (string key for JSON).
        var frames: [String: CodableRect] = [:]
        var hotKeys: [HotKeyAction: KeyCombo] = HotKeyAction.defaults
        var pedalKeysGlobal = false
        var speechLocale: String?
        var ai = AISettings()

        init() {}
        // Tolerate older blobs missing newer keys.
        init(from decoder: Decoder) throws {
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

    var s: Stored { didSet { save() } }

    static let wpmRange = 60.0...400.0
    private let defaults: UserDefaults
    private static let key = "settings.v1"

    init(defaults: UserDefaults = .standard) {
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

    func nudgeWPM(_ delta: Double) { s.wpm = min(Self.wpmRange.upperBound, max(Self.wpmRange.lowerBound, s.wpm + delta)) }
    func nudgeFont(_ delta: Double) {
        s.appearance.fontSize = min(Appearance.fontRange.upperBound, max(Appearance.fontRange.lowerBound, s.appearance.fontSize + delta))
    }
}

struct CodableRect: Codable, Hashable, Sendable {
    var x, y, width, height: Double
    init(_ r: CGRect) { x = r.origin.x; y = r.origin.y; width = r.width; height = r.height }
    var rect: CGRect { CGRect(x: x, y: y, width: width, height: height) }
}
