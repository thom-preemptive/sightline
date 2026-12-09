// SPDX-License-Identifier: GPL-3.0-or-later
import CoreGraphics

/// Where the scroll column sits for a reading position. Shared by the Mac and iOS scroll strips.
public enum ScrollGeometry {
    /// Y (in column coordinates) of a fractional word position, interpolated through its block's height
    /// so the reading line glides through multi-line paragraphs.
    public static func yOffset(for position: Double, script: Script, blockFrames: [Int: CGRect], fontSize: Double) -> CGFloat {
        guard let bi = script.blockIndex(containing: Int(position)) else {
            return blockFrames.values.map(\.maxY).max() ?? 0
        }
        let block = script.blocks[bi]
        guard let frame = blockFrames[block.id], let range = block.wordRange else { return 0 }
        let frac = min(1, max(0, (position - Double(range.lowerBound)) / Double(range.count)))
        let lineHeight = fontSize * 1.25
        return frame.minY + lineHeight / 2 + CGFloat(frac) * max(0, frame.height - lineHeight)
    }
}
