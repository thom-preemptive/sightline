// SPDX-License-Identifier: GPL-3.0-or-later
import Foundation

/// Decides how much of the manual speed to use right now (D6, D17).
/// The manual WPM is always the ceiling: the factor is 0…1.
struct Pacer: Sendable {
    struct Input: Sendable {
        var voiceMode: VoiceMode
        var displayMode: DisplayMode
        /// Current display position (word index, fractional in Scroll).
        var position: Double
        /// Next word the speaker will say, from speech-follow, if tracking.
        var spokenIndex: Int?
        /// Seconds since the last successful alignment.
        var sinceAlignment: Double
        /// Seconds since voice activity was last detected.
        var sinceSpeech: Double
        /// Words in the RSVP/PRISM chunk on screen (for hold-until-caught-up).
        var chunkWords: Int = 1
    }

    enum State: Equatable, Sendable { case manual, tracking, gate, waiting }

    /// How far the display may run ahead of the speaker, in words.
    var scrollLead = 5.0
    /// Alignment older than this counts as lost; fall back to the activity gate (D5).
    var trackingTimeout = 3.0
    /// Keep moving this long after speech stops (natural micro-pauses).
    var speechHangover = 0.6

    func factor(_ i: Input) -> (factor: Double, state: State) {
        switch i.voiceMode {
        case .manual:
            return (1, .manual)
        case .activity:
            return (i.sinceSpeech <= speechHangover ? 1 : 0, .gate)
        case .follow:
            guard let spoken = i.spokenIndex, i.sinceAlignment <= trackingTimeout else {
                // Lost or not yet acquired: behave like the activity gate.
                return (i.sinceSpeech <= speechHangover ? 1 : 0, .gate)
            }
            let lead = i.displayMode.isSerial ? Double(i.chunkWords + 1) : scrollLead
            let ahead = i.position - Double(spoken)
            // Hold when the display is a full lead ahead; ease off as it approaches.
            let f = min(1, max(0, (lead - ahead) / lead))
            // Speaker silent and display caught up: stop rather than creep.
            if i.sinceSpeech > speechHangover, ahead >= 0 { return (0, .waiting) }
            return (f, .tracking)
        }
    }
}
