// SPDX-License-Identifier: GPL-3.0-or-later
import Testing
@testable import SightlineCore

struct ScriptTests {
    @Test func headingsParagraphsAndLists() {
        let s = Script.parse("""
        # Welcome back

        Hello there, friends.
        Second line joins.

        - first item
        2. second item
        """)
        #expect(s.blocks.map(\.kind) == [.heading(level: 1), .paragraph, .listItem, .listItem])
        #expect(s.blocks[1].words.map(\.text) == ["Hello", "there,", "friends.", "Second", "line", "joins."])
        #expect(s.words.map(\.index) == Array(0..<s.wordCount))
        #expect(s.blocks[2].words.map(\.text) == ["first", "item"])
    }

    @Test func stripsNonSpokenContent() {
        let s = Script.parse("""
        See [the docs](https://x.y) and ![logo](a.png) now `code`.

        ```swift
        let hidden = true
        ```
        """)
        #expect(s.words.map(\.text) == ["See", "the", "docs", "and", "now", "code."])
    }

    @Test func htmlCommentsBecomeStageDirections() {
        let s = Script.parse("""
        Before <!-- smile --> after.
        <!-- multi
        line -->
        End.
        """)
        let kinds = s.blocks.map(\.kind)
        #expect(kinds.contains(.stageDirection("smile")))
        #expect(kinds.contains(.stageDirection("multi line")))
        #expect(!s.words.map(\.text).contains("smile"))
        #expect(s.words.map(\.text) == ["Before", "after.", "End."])
    }

    @Test func emphasisStyles() {
        let s = Script.parse("This is **very important**, and *gently* said.")
        let styles = Dictionary(uniqueKeysWithValues: s.words.map { ($0.text, $0.style) })
        #expect(styles["very"] == .bold)
        #expect(styles["important,"] == .bold)
        #expect(styles["gently"] == .italic)
        #expect(styles["said."] == [])
    }

    @Test func wordLinesTrackSource() {
        let s = Script.parse("One\n\nTwo three")
        #expect(s.words.map(\.line) == [0, 2, 2])
    }

    @Test func normalize() {
        #expect(Script.normalize("Don't!") == "dont")
        #expect(Script.normalize("“Eye.”") == "eye")
    }
}

struct RSVPChunkerTests {
    let script = Script.parse("Look them in the eye. Read every word, slowly and carefully.\n\n<!-- pause -->\n\nNext.")

    @Test func phraseChunksBreakAtPunctuation() {
        let chunks = RSVPChunker.chunks(for: script, maxWords: 3).filter { !$0.isBeat }
        #expect(chunks.map(\.text) == ["Look them in", "the eye.", "Read every word,", "slowly and carefully.", "Next."])
    }

    @Test func singleWordMode() {
        let chunks = RSVPChunker.chunks(for: script, maxWords: 1).filter { !$0.isBeat }
        #expect(chunks.count == script.wordCount)
    }

    @Test func dwellMultipliers() {
        let chunks = RSVPChunker.chunks(for: script, maxWords: 3)
        let plain = chunks.first { $0.text == "Look them in" }!
        let sentence = chunks.first { $0.text == "the eye." }!
        let clause = chunks.first { $0.text == "Read every word," }!
        #expect(plain.units == 3)
        #expect(sentence.units == 4)       // 2 words × 2.0
        #expect(clause.units == 4.5)       // 3 words × 1.5
        #expect(plain.seconds(wpm: 180) == 1)
    }

    @Test func stageDirectionBeat() {
        let chunks = RSVPChunker.chunks(for: script, maxWords: 3)
        #expect(chunks.contains { $0.stageDirection == "pause" && $0.isBeat })
    }

    @Test func orpNeverOnSpace() {
        for text in ["in the", "a b c", "Look them in"] {
            let i = RSVPChunker.orpOffset(in: text)!
            #expect(Array(text)[i] != " ")
        }
    }

    @Test func chunkLookupByWord() {
        let chunks = RSVPChunker.chunks(for: script, maxWords: 3)
        let i = RSVPChunker.chunkIndex(containing: 4, in: chunks)
        #expect(chunks[i].text == "the eye.")
    }
}

struct ScriptAlignerTests {
    let aligner = ScriptAligner(words: "Good morning everyone and welcome to the quarterly review where we will walk through the numbers together".split(separator: " ").map(String.init))

    @Test func exactTail() {
        let m = aligner.align(spoken: ["welcome", "to", "the", "quarterly"], near: 0)
        #expect(m?.nextIndex == 8)
    }

    @Test func toleratesAdLib() {
        let m = aligner.align(spoken: ["the", "uh", "quarterly", "review"], near: 5)
        #expect(m?.nextIndex == 9)
    }

    @Test func toleratesSkippedWord() {
        let m = aligner.align(spoken: ["walk", "the", "numbers"], near: 10)
        #expect(m?.nextIndex == 16)
    }

    @Test func recognizerSpellingDrift() {
        let m = aligner.align(spoken: ["quarterley", "reveiw"], near: 6)
        #expect(m?.nextIndex == 9)
    }

    @Test func offScriptReturnsNil() {
        #expect(aligner.align(spoken: ["pizza", "tonight", "maybe"], near: 3) == nil)
    }

    @Test func prefersNearbyRepeat() {
        let a = ScriptAligner(words: ["thank", "you", "a", "b", "c", "d", "e", "f", "thank", "you"])
        #expect(a.align(spoken: ["thank", "you"], near: 8)?.nextIndex == 10)
        #expect(a.align(spoken: ["thank", "you"], near: 0)?.nextIndex == 2)
    }

    @Test func editDistance() {
        #expect(ScriptAligner.editDistance("kitten", "sitting") == 3)
    }
}
