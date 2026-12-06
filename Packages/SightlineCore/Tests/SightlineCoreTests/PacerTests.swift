// SPDX-License-Identifier: GPL-3.0-or-later
import Testing
@testable import SightlineCore

struct PacerTests {
    let pacer = Pacer()

    func input(_ mode: VoiceMode, pos: Double = 10, spoken: Int? = nil, sinceAlign: Double = .infinity,
               sinceSpeech: Double = .infinity, display: DisplayMode = .scroll, chunk: Int = 1) -> Pacer.Input {
        Pacer.Input(voiceMode: mode, displayMode: display, position: pos, spokenIndex: spoken,
                    sinceAlignment: sinceAlign, sinceSpeech: sinceSpeech, chunkWords: chunk)
    }

    @Test func manualIsFullSpeed() {
        #expect(pacer.factor(input(.manual)).factor == 1)
    }

    @Test func activityGate() {
        #expect(pacer.factor(input(.activity, sinceSpeech: 0.1)).factor == 1)
        #expect(pacer.factor(input(.activity, sinceSpeech: 2)).factor == 0)
    }

    @Test func followNeverExceedsCeiling() {
        // Display far behind the speaker: full ceiling speed, never more.
        let r = pacer.factor(input(.follow, pos: 0, spoken: 15, sinceAlign: 0.2, sinceSpeech: 0.1))
        #expect(r.factor == 1)
        #expect(r.state == .tracking)
    }

    @Test func followHoldsWhenAhead() {
        let r = pacer.factor(input(.follow, pos: 20, spoken: 15, sinceAlign: 0.2, sinceSpeech: 0.1))
        #expect(r.factor == 0)
    }

    @Test func followEasesAsItApproachesLead() {
        let f = pacer.factor(input(.follow, pos: 12.5, spoken: 10, sinceAlign: 0.2, sinceSpeech: 0.1)).factor
        #expect(f > 0 && f < 1)
    }

    @Test func followWaitsForSilentSpeaker() {
        let r = pacer.factor(input(.follow, pos: 10, spoken: 10, sinceAlign: 0.5, sinceSpeech: 2))
        #expect(r == (0, .waiting))
    }

    @Test func lostTrackingFallsBackToGate() {
        let r = pacer.factor(input(.follow, spoken: 10, sinceAlign: 10, sinceSpeech: 0.1))
        #expect(r == (1, .gate))
    }

    @Test func rsvpHoldsUntilCaughtUp() {
        // 3-word chunk: lead is 4 words.
        let r = pacer.factor(input(.follow, pos: 14, spoken: 10, sinceAlign: 0.2, sinceSpeech: 0.1, display: .rsvp, chunk: 3))
        #expect(r.factor == 0)
    }
}
