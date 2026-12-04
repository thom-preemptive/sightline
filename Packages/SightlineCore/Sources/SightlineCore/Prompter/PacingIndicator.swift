// SPDX-License-Identifier: GPL-3.0-or-later
import SwiftUI

/// The colored dot and label that say how voice pacing is doing. Shared by both apps.
public enum PacingIndicator {
    @MainActor
    public static func make(voice: VoiceEngine, voiceMode: VoiceMode, engine: PlaybackEngine) -> (color: Color, label: String) {
        switch voice.status {
        case .failed: return (.orange, "Voice error")
        case .starting: return (.yellow, "Starting mic…")
        default: break
        }
        switch voiceMode {
        case .manual: return (.gray, "Manual")
        case .activity: return (voice.isSpeaking ? .green : .gray, "Voice activity")
        case .follow:
            switch engine.pacingState {
            case .tracking: return (.green, "Following")
            case .waiting: return (.blue, "Waiting for you")
            case .gate: return (voice.isSpeaking ? .yellow : .gray, engine.voice.spokenIndex == nil ? "Listening" : "Re-finding place")
            case .manual: return (.gray, "Manual")
            }
        }
    }
}
