// SPDX-License-Identifier: GPL-3.0-or-later
import Foundation

struct RSVPTiming: Codable, Hashable, Sendable {
    var commaMultiplier = 1.5
    var sentenceMultiplier = 2.0
    /// Extra word-units per character beyond `longWordThreshold`, capped at `longWordMaxBonus`.
    var longWordThreshold = 8
    var longWordPerChar = 0.08
    var longWordMaxBonus = 0.6
    /// Word-units for a paragraph break or stage-direction beat.
    var beatUnits = 1.5
}

/// One RSVP flash: a word or short phrase, or a blank/stage-direction beat (D15, D16).
struct RSVPChunk: Hashable, Sendable {
    let text: String
    /// Words shown; empty for beats.
    let wordRange: Range<Int>
    /// Duration in word-units; seconds = units × 60 / wpm.
    let units: Double
    /// Character offset of the fixation letter in `text`, nil for beats.
    let orp: Int?
    let stageDirection: String?

    var isBeat: Bool { wordRange.isEmpty }

    func seconds(wpm: Double) -> Double { units * 60 / max(wpm, 1) }
}

enum RSVPChunker {
    static func chunks(for script: Script, maxWords: Int, timing: RSVPTiming = .init()) -> [RSVPChunk] {
        var out: [RSVPChunk] = []
        let maxWords = max(1, maxWords)

        for block in script.blocks {
            if case let .stageDirection(text) = block.kind {
                out.append(beat(timing, stage: text, at: out.last?.wordRange.upperBound ?? 0))
                continue
            }
            var group: [ScriptWord] = []
            func emit() {
                guard let first = group.first, let last = group.last else { return }
                let text = group.map(\.text).joined(separator: " ")
                var units = group.reduce(0.0) { acc, w in
                    let len = Script.normalize(w.text).count
                    let bonus = min(timing.longWordMaxBonus, Double(max(0, len - timing.longWordThreshold)) * timing.longWordPerChar)
                    return acc + 1 + bonus
                }
                if endsSentence(last.text) { units *= timing.sentenceMultiplier }
                else if endsClause(last.text) { units *= timing.commaMultiplier }
                out.append(RSVPChunk(text: text, wordRange: first.index..<(last.index + 1), units: units,
                                     orp: orpOffset(in: text), stageDirection: nil))
                group = []
            }
            for word in block.words {
                group.append(word)
                if group.count >= maxWords || endsClause(word.text) || endsSentence(word.text) { emit() }
            }
            emit()
            out.append(beat(timing, stage: nil, at: block.words.last.map { $0.index + 1 } ?? 0))
        }
        if out.last?.isBeat == true, out.last?.stageDirection == nil { out.removeLast() }
        return out
    }

    /// Fixation offset for a chunk: the ORP rule applied to the whole phrase,
    /// snapped to the nearest letter so it never lands on a space.
    static func orpOffset(in text: String) -> Int? {
        let chars = Array(text)
        guard !chars.isEmpty else { return nil }
        if !text.contains(" ") { return ORP.characterIndex(in: text) }
        let letters = chars.indices.filter { chars[$0].isLetter || chars[$0].isNumber }
        guard let first = letters.first, let last = letters.last else { return nil }
        let target = first + ORP.letterIndex(forLength: last - first + 1)
        let scaled = first + Int((Double(last - first + 1) * 0.35).rounded(.down))
        let goal = max(target, scaled)
        return letters.min { abs($0 - goal) < abs($1 - goal) }
    }

    static func chunkIndex(containing wordIndex: Int, in chunks: [RSVPChunk]) -> Int {
        chunks.firstIndex { !$0.isBeat && ($0.wordRange.contains(wordIndex) || $0.wordRange.lowerBound > wordIndex) }
            ?? max(0, chunks.count - 1)
    }

    private static func beat(_ t: RSVPTiming, stage: String?, at index: Int) -> RSVPChunk {
        RSVPChunk(text: stage ?? "", wordRange: index..<index, units: t.beatUnits, orp: nil, stageDirection: stage)
    }

    static func endsSentence(_ w: String) -> Bool {
        let core = w.trimmingCharacters(in: CharacterSet(charactersIn: "\"')]”’»"))
        return core.hasSuffix(".") || core.hasSuffix("!") || core.hasSuffix("?") || core.hasSuffix("…")
    }

    static func endsClause(_ w: String) -> Bool {
        let core = w.trimmingCharacters(in: CharacterSet(charactersIn: "\"')]”’»"))
        return core.hasSuffix(",") || core.hasSuffix(";") || core.hasSuffix(":") || core.hasSuffix("—") || core.hasSuffix("–")
    }
}
