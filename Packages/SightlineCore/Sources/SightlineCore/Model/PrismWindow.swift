// SPDX-License-Identifier: GPL-3.0-or-later
import Foundation

/// The three word slots PRISM shows (D42): previous (dim, left), current (fixation, center),
/// next (gray, right). Neighbours never cross a paragraph boundary.
public struct PrismWindow: Equatable, Sendable {
    public var previous: Int?
    public var current: Int?
    public var next: Int?

    public init(previous: Int? = nil, current: Int? = nil, next: Int? = nil) {
        self.previous = previous
        self.current = current
        self.next = next
    }

    public static func make(script: Script, chunk: RSVPChunk?) -> PrismWindow {
        guard let chunk else { return PrismWindow() }
        if chunk.isBeat {
            // Paragraph beat: hold the paragraph's last word with the right slot empty.
            // Stage-direction beats show their cue instead of words.
            let last = chunk.wordRange.lowerBound - 1
            guard chunk.stageDirection == nil, script.words.indices.contains(last) else { return PrismWindow() }
            return make(script: script, current: last, showNext: false)
        }
        return make(script: script, current: chunk.wordRange.lowerBound, showNext: true)
    }

    public static func make(script: Script, current: Int, showNext: Bool) -> PrismWindow {
        guard script.words.indices.contains(current) else { return PrismWindow() }
        let block = script.blockIndex(containing: current)
        func sameBlock(_ i: Int) -> Bool {
            script.words.indices.contains(i) && script.blockIndex(containing: i) == block
        }
        return PrismWindow(
            previous: sameBlock(current - 1) ? current - 1 : nil,
            current: current,
            next: showNext && sameBlock(current + 1) ? current + 1 : nil
        )
    }
}
