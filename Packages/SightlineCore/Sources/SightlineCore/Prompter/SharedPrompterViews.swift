// SPDX-License-Identifier: GPL-3.0-or-later
import CoreText
import SwiftUI

// Prompter views shared by the macOS and iOS apps (D71). Platform windows, scrolling hosts and
// chrome stay in each app.

public struct ScriptColumn: View, Equatable {
    public let script: Script
    public let fontSize: Double
    public let readUpTo: Int
    public let width: CGFloat
    public var onFrames: ([Int: CGRect]) -> Void

    public init(script: Script, fontSize: Double, readUpTo: Int, width: CGFloat, onFrames: @escaping ([Int: CGRect]) -> Void) {
        self.script = script
        self.fontSize = fontSize
        self.readUpTo = readUpTo
        self.width = width
        self.onFrames = onFrames
    }

    public nonisolated static func == (a: Self, b: Self) -> Bool {
        a.readUpTo == b.readUpTo && a.fontSize == b.fontSize && a.width == b.width && a.script == b.script
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: fontSize * 0.55) {
            ForEach(script.blocks) { block in
                BlockView(block: block, fontSize: fontSize, readUpTo: clamp(readUpTo, to: block))
                    .equatable()
                    .anchorPreference(key: BlockFramesKey.self, value: .bounds) { [block.id: $0] }
            }
        }
        .frame(width: width, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
        .overlayPreferenceValue(BlockFramesKey.self) { anchors in
            GeometryReader { geo in
                let frames = anchors.mapValues { geo[$0] }
                Color.clear.onChange(of: frames, initial: true) { onFrames(frames) }
            }
        }
    }

    private func clamp(_ i: Int, to block: ScriptBlock) -> Int {
        guard let r = block.wordRange else { return i < 0 ? -1 : 0 }
        return min(max(i, r.lowerBound - 1), r.upperBound)
    }
}

private struct BlockFramesKey: PreferenceKey {
    static let defaultValue: [Int: Anchor<CGRect>] = [:]
    static func reduce(value: inout [Int: Anchor<CGRect>], nextValue: () -> [Int: Anchor<CGRect>]) {
        value.merge(nextValue()) { $1 }
    }
}

public struct BlockView: View, Equatable {
    let block: ScriptBlock
    let fontSize: Double
    /// Words with index < readUpTo are dimmed.
    let readUpTo: Int

    public init(block: ScriptBlock, fontSize: Double, readUpTo: Int) {
        self.block = block
        self.fontSize = fontSize
        self.readUpTo = readUpTo
    }

    public var body: some View {
        switch block.kind {
        case .stageDirection(let text):
            Text("⟨ \(text) ⟩")
                .font(.system(size: fontSize * 0.6, weight: .regular).italic())
                .foregroundStyle(Color(white: 0.45))
                .frame(maxWidth: .infinity, alignment: .center)
        case .heading(let level):
            Text(attributed(scale: level == 1 ? 1.25 : 1.1, weight: .bold))
                .foregroundStyle(Color(red: 1, green: 0.85, blue: 0.55))
        case .listItem:
            HStack(alignment: .firstTextBaseline, spacing: fontSize * 0.4) {
                Text("•").font(.system(size: fontSize)).foregroundStyle(.gray)
                Text(attributed(scale: 1, weight: .medium))
            }
        case .paragraph:
            Text(attributed(scale: 1, weight: .medium))
        }
    }

    private func attributed(scale: Double, weight: Font.Weight) -> AttributedString {
        var out = AttributedString()
        for (i, word) in block.words.enumerated() {
            var w = AttributedString(word.text + (i < block.words.count - 1 ? " " : ""))
            var font = Font.system(size: fontSize * scale, weight: word.style.contains(.bold) ? .heavy : weight)
            if word.style.contains(.italic) { font = font.italic() }
            w.font = font
            w.foregroundColor = word.index < readUpTo ? Color(white: 0.38) : .white
            out += w
        }
        return out
    }
}

public struct ReadingLineMarker: View {
    public init() {}

    public var body: some View {
        HStack {
            Triangle().fill(.red).frame(width: 9, height: 12)
            Spacer()
            Triangle().fill(.red).frame(width: 9, height: 12).scaleEffect(x: -1)
        }
        .padding(.horizontal, 4)
        .frame(height: 2)
        .allowsHitTesting(false)
    }
}

private struct Triangle: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: r.minX, y: r.minY))
            p.addLine(to: CGPoint(x: r.maxX, y: r.midY))
            p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
            p.closeSubpath()
        }
    }
}

// MARK: - RSVP

public struct RSVPView: View {
    let engine: PlaybackEngine
    var fontSize: Double

    public init(engine: PlaybackEngine, fontSize: Double) {
        self.engine = engine
        self.fontSize = fontSize
    }

    public var body: some View {
        let chunk = engine.currentChunk
        GeometryReader { geo in
            let midY = geo.size.height / 2
            ZStack {
                // Guide ticks above and below the fixation point (D14).
                VStack(spacing: fontSize * 1.3) {
                    Capsule().fill(.red.opacity(0.7)).frame(width: 2, height: fontSize * 0.35)
                    Capsule().fill(.red.opacity(0.7)).frame(width: 2, height: fontSize * 0.35)
                }
                .position(x: geo.size.width / 2, y: midY)

                if let chunk {
                    if chunk.isBeat {
                        if let stage = chunk.stageDirection {
                            Text("⟨ \(stage) ⟩")
                                .font(.system(size: fontSize * 0.55).italic())
                                .foregroundStyle(Color(white: 0.45))
                                .position(x: geo.size.width / 2, y: midY)
                        }
                    } else {
                        ORPWord(text: chunk.text, orp: chunk.orp, fontSize: fontSize)
                            .frame(width: geo.size.width)
                            .position(x: geo.size.width / 2, y: midY)
                    }
                }
            }
        }
    }
}

// MARK: - PRISM

/// PRISM (D65): previous · current · next on one line. The current word's fixation letter is
/// pinned to the same center point as RSVP; neighbours sit a space away in the same type, grayed.
/// Words keep their identity as they move, so each advance slides the row left.
public struct PrismView: View {
    let engine: PlaybackEngine
    var fontSize: Double

    public init(engine: PlaybackEngine, fontSize: Double) {
        self.engine = engine
        self.fontSize = fontSize
    }

    static let red = Color(red: 1, green: 0.23, blue: 0.19)

    public var body: some View {
        let chunk = engine.currentChunk
        let window = PrismWindow.make(script: engine.script, chunk: chunk)
        let words = engine.script.words
        let font = TextMeasure.semiboldSystemFont(size: fontSize)
        GeometryReader { geo in
            let midY = geo.size.height / 2
            let cx = geo.size.width / 2
            ZStack {
                VStack(spacing: fontSize * 1.3) {
                    Capsule().fill(.red.opacity(0.7)).frame(width: 2, height: fontSize * 0.35)
                    Capsule().fill(.red.opacity(0.7)).frame(width: 2, height: fontSize * 0.35)
                }
                .position(x: cx, y: midY)

                if let stage = chunk?.stageDirection {
                    Text("⟨ \(stage) ⟩")
                        .font(.system(size: fontSize * 0.55).italic())
                        .foregroundStyle(Color(white: 0.45))
                        .position(x: cx, y: midY)
                } else if window.current != nil {
                    let layout = Self.layout(window: window, words: words, centerX: cx) { TextMeasure.width(of: $0, font: font) }
                    ForEach(layout, id: \.index) { slot in
                        slotText(words[slot.index].text, role: slot.role)
                            .fixedSize()
                            .position(x: slot.midX, y: midY)
                            .transition(.opacity)
                    }
                }
            }
            .animation(.easeOut(duration: 0.08), value: window)
        }
    }

    enum Role { case previous, current, next }
    struct Slot { let index: Int; let role: Role; let midX: CGFloat }

    private func slotText(_ word: String, role: Role) -> some View {
        let font = Font.system(size: fontSize, weight: .semibold)
        return Group {
            switch role {
            case .current:
                let chars = Array(word)
                let i = ORP.characterIndex(in: word) ?? 0
                let before = String(chars.prefix(i))
                let pivot = chars.indices.contains(i) ? String(chars[i]) : ""
                let after = chars.count > i + 1 ? String(chars[(i + 1)...]) : ""
                Text("\(before)\(Text(pivot).foregroundStyle(Self.red))\(after)").foregroundStyle(.white)
            case .previous:
                Text(word).foregroundStyle(Color(white: 0.38))
            case .next:
                Text(word).foregroundStyle(Color(white: 0.55))
            }
        }
        .font(font)
        .lineLimit(1)
    }

    /// Horizontal centers for each visible word, with the current word's fixation letter at `centerX`.
    static func layout(window: PrismWindow, words: [ScriptWord], centerX: CGFloat, width: (String) -> CGFloat) -> [Slot] {
        guard let current = window.current else { return [] }
        let text = words[current].text
        let chars = Array(text)
        let i = ORP.characterIndex(in: text) ?? 0
        let prefix = width(String(chars.prefix(i)))
        let pivot = chars.indices.contains(i) ? width(String(chars[i])) : 0
        let start = centerX - prefix - pivot / 2
        let w = width(text)
        let gap = width(" ")
        var slots = [Slot(index: current, role: .current, midX: start + w / 2)]
        if let p = window.previous {
            let pw = width(words[p].text)
            slots.append(Slot(index: p, role: .previous, midX: start - gap - pw / 2))
        }
        if let n = window.next {
            let nw = width(words[n].text)
            slots.append(Slot(index: n, role: .next, midX: start + w + gap + nw / 2))
        }
        return slots
    }
}

/// Word or phrase with the fixation letter pinned to the horizontal center.
public struct ORPWord: View {
    let text: String
    let orp: Int?
    let fontSize: Double

    public init(text: String, orp: Int?, fontSize: Double) {
        self.text = text
        self.orp = orp
        self.fontSize = fontSize
    }

    public var body: some View {
        let chars = Array(text)
        let i = orp ?? 0
        let before = String(chars.prefix(i))
        let pivot = chars.indices.contains(i) ? String(chars[i]) : ""
        let after = chars.count > i + 1 ? String(chars[(i + 1)...]) : ""
        let font = Font.system(size: fontSize, weight: .semibold, design: .default)
        HStack(spacing: 0) {
            Text(before).frame(maxWidth: .infinity, alignment: .trailing)
            Text(pivot).foregroundStyle(Color(red: 1, green: 0.23, blue: 0.19))
            Text(after).frame(maxWidth: .infinity, alignment: .leading)
        }
        .font(font)
        .foregroundStyle(.white)
        .lineLimit(1)
        .minimumScaleFactor(0.4)
    }
}

public struct ProgressHairline: View {
    var progress: Double

    public init(progress: Double) { self.progress = progress }

    public var body: some View {
        GeometryReader { g in
            Rectangle().fill(Color.white.opacity(0.15))
                .frame(width: g.size.width * min(1, max(0, progress)), height: 2)
                .frame(maxHeight: .infinity, alignment: .bottom)
        }
        .allowsHitTesting(false)
    }
}

/// Text measurement through Core Text, so PRISM's layout works the same on macOS and iOS.
enum TextMeasure {
    /// The system font at semibold weight, matching `Font.system(size:weight: .semibold)`.
    static func semiboldSystemFont(size: CGFloat) -> CTFont {
        let base = CTFontCreateUIFontForLanguage(.system, size, nil)!
        let traits = [kCTFontWeightTrait: 0.3 as CGFloat] as CFDictionary   // .semibold
        let desc = CTFontDescriptorCreateCopyWithAttributes(CTFontCopyFontDescriptor(base),
                                                             [kCTFontTraitsAttribute: traits] as CFDictionary)
        return CTFontCreateWithFontDescriptor(desc, size, nil)
    }

    static func width(of string: String, font: CTFont) -> CGFloat {
        let attr = NSAttributedString(string: string, attributes: [NSAttributedString.Key(kCTFontAttributeName as String): font])
        return CGFloat(CTLineGetTypographicBounds(CTLineCreateWithAttributedString(attr), nil, nil, nil))
    }
}
