// SPDX-License-Identifier: GPL-3.0-or-later
import Foundation
import Testing
@testable import SightlineCore

struct PrismWindowTests {
    let script = Script.parse("One two three.\n\nFour five.")
    var chunks: [RSVPChunk] { RSVPChunker.chunks(for: script, maxWords: 1) }

    @Test func paragraphStartHasNoPrevious() {
        let w = PrismWindow.make(script: script, chunk: chunks[0])
        #expect(w == PrismWindow(previous: nil, current: 0, next: 1))
    }

    @Test func middleWordHasBothNeighbours() {
        let w = PrismWindow.make(script: script, chunk: chunks[1])
        #expect(w == PrismWindow(previous: 0, current: 1, next: 2))
    }

    @Test func lastWordOfParagraphHasNoNext() {
        let w = PrismWindow.make(script: script, chunk: chunks[2])
        #expect(w == PrismWindow(previous: 1, current: 2, next: nil))
    }

    @Test func beatHoldsLastWordWithEmptyRight() {
        let beat = chunks[3]
        #expect(beat.isBeat)
        #expect(PrismWindow.make(script: script, chunk: beat) == PrismWindow(previous: 1, current: 2, next: nil))
    }

    @Test func nextParagraphDoesNotLookBack() {
        let first = chunks.first { !$0.isBeat && $0.wordRange.lowerBound == 3 }!
        #expect(PrismWindow.make(script: script, chunk: first) == PrismWindow(previous: nil, current: 3, next: 4))
    }

    @Test func stageDirectionBeatShowsNoWords() {
        let s = Script.parse("Hello there.\n\n<!-- smile -->\n\nNext.")
        let stage = RSVPChunker.chunks(for: s, maxWords: 1).first { $0.stageDirection != nil }
        #expect(PrismWindow.make(script: s, chunk: stage) == PrismWindow())
    }
}

@MainActor
struct PrismEngineTests {
    func engine(_ md: String) -> PlaybackEngine {
        let e = PlaybackEngine(settings: AppSettings(defaults: UserDefaults(suiteName: "sightline-tests-\(UUID().uuidString)")!))
        e.load(Script.parse(md))
        return e
    }

    @Test func prismUsesSingleWordChunksEvenWhenRSVPGroups() {
        let e = engine("Look them in the eye and read every word")
        e.settings.s.rsvpMaxWords = 3
        e.setMode(.prism)
        #expect(e.chunks.filter { !$0.isBeat }.allSatisfy { $0.wordRange.count == 1 })
        e.setMode(.rsvp)
        #expect(e.chunks.contains { $0.wordRange.count > 1 })
    }

    @Test func switchingToPrismKeepsWord() {
        let e = engine("Look them in the eye and read every word")
        e.seek(to: 5)
        e.setMode(.prism)
        #expect(e.currentChunk?.wordRange == 5..<6)
    }

    @Test func modeCycleCoversAllThree() {
        #expect(DisplayMode.scroll.next == .rsvp)
        #expect(DisplayMode.rsvp.next == .prism)
        #expect(DisplayMode.prism.next == .scroll)
    }
}

struct PrismLayoutTests {
    let script = Script.parse("alpha bravo charlie")

    /// Fixed-width measure: 10 points per character, including the space.
    func measure(_ s: String) -> CGFloat { CGFloat(s.count) * 10 }

    @Test func currentWordPivotSitsOnCenterAndNeighboursAreSpaced() {
        let window = PrismWindow(previous: 0, current: 1, next: 2)
        let slots = PrismView.layout(window: window, words: script.words, centerX: 500, width: measure)
        let cur = slots.first { $0.role == .current }!
        let orp = ORP.characterIndex(in: "bravo")!
        let start = cur.midX - 25                    // "bravo" is 50 wide
        #expect(start + CGFloat(orp) * 10 + 5 == 500) // pivot letter's center on centerX
        let prev = slots.first { $0.role == .previous }!
        let next = slots.first { $0.role == .next }!
        #expect(prev.midX == start - 10 - 25)        // gap one space, "alpha" 50 wide
        #expect(next.midX == start + 50 + 10 + 35)   // "charlie" 70 wide
    }

    @Test func coreTextMeasuresRealText() {
        let font = TextMeasure.semiboldSystemFont(size: 40)
        let a = TextMeasure.width(of: "Sightline", font: font)
        #expect(a > 100 && a < 300)
        #expect(TextMeasure.width(of: "Sightline Sightline", font: font) > a * 2)
    }
}
