// SPDX-License-Identifier: GPL-3.0-or-later
import SwiftUI

/// Root content of the prompter strip.
struct PrompterRootView: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        let a = app.settings.s.appearance
        GeometryReader { geo in
            ZStack {
                Color.black
                if app.engine.script.wordCount == 0 {
                    EmptyPrompterView(fontSize: a.fontSize)
                } else if app.engine.mode == .rsvp {
                    RSVPView(fontSize: a.fontSize, lookAhead: app.settings.s.rsvpLookAhead)
                } else {
                    ScrollPrompterView(appearance: a, size: geo.size)
                }
            }
            .scaleEffect(x: a.mirror ? -1 : 1, y: 1)
            .overlay(alignment: .topTrailing) { StatusBadge().padding(8) }
            .overlay(alignment: .bottom) { ProgressHairline(progress: app.engine.progress) }
        }
        .contentShape(Rectangle())
        .onTapGesture(count: 2) { app.jumpEditorToCurrentLine() }
        .help("Double-click to jump to this line in the editor")
    }
}

private struct EmptyPrompterView: View {
    var fontSize: Double
    var body: some View {
        VStack(spacing: 6) {
            Text("Sightline").font(.system(size: min(fontSize, 40), weight: .semibold, design: .rounded))
            Text("Open a Markdown script from the control window (⌘O)").font(.system(size: 14))
                .foregroundStyle(.secondary)
        }
        .foregroundStyle(.white)
    }
}

// MARK: - Scroll

struct ScrollPrompterView: View {
    @Environment(AppModel.self) private var app
    var appearance: Appearance
    var size: CGSize
    @State private var blockFrames: [Int: CGRect] = [:]

    var body: some View {
        let engine = app.engine
        let readY = size.height * appearance.readingLine
        let y = yOffset(for: engine.position)
        let readUpTo = appearance.dimReadText ? Int(engine.position) : -1

        ZStack(alignment: .top) {
            VStack(alignment: .leading, spacing: appearance.fontSize * 0.55) {
                ForEach(engine.script.blocks) { block in
                    BlockView(block: block, fontSize: appearance.fontSize,
                              readUpTo: clamp(readUpTo, to: block))
                        .equatable()
                        .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("script")) } action: { blockFrames[block.id] = $0 }
                }
            }
            .frame(width: max(100, size.width * appearance.lineWidth), alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
            .coordinateSpace(.named("script"))
            .offset(y: readY - y)

            if appearance.showReadingLine {
                ReadingLineMarker().offset(y: readY - 1)
            }
        }
        .frame(width: size.width, height: size.height, alignment: .top)
        .clipped()
    }

    /// Y of a fractional word position: interpolated through its block's height.
    private func yOffset(for position: Double) -> CGFloat {
        let script = app.engine.script
        guard let bi = script.blockIndex(containing: Int(position)) else {
            return blockFrames.values.map(\.maxY).max() ?? 0
        }
        let block = script.blocks[bi]
        guard let frame = blockFrames[block.id], let range = block.wordRange else { return 0 }
        let frac = min(1, max(0, (position - Double(range.lowerBound)) / Double(range.count)))
        // Keep the first line of the block on the reading line, not its top edge.
        let lineHeight = appearance.fontSize * 1.25
        return frame.minY + lineHeight / 2 + CGFloat(frac) * max(0, frame.height - lineHeight)
    }

    private func clamp(_ i: Int, to block: ScriptBlock) -> Int {
        guard let r = block.wordRange else { return i < 0 ? -1 : 0 }
        return min(max(i, r.lowerBound - 1), r.upperBound)
    }
}

struct BlockView: View, Equatable {
    let block: ScriptBlock
    let fontSize: Double
    /// Words with index < readUpTo are dimmed.
    let readUpTo: Int

    var body: some View {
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

struct ReadingLineMarker: View {
    var body: some View {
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

struct RSVPView: View {
    @Environment(AppModel.self) private var app
    var fontSize: Double
    var lookAhead: Bool

    var body: some View {
        let chunk = app.engine.currentChunk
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

                if lookAhead, let next = app.engine.nextChunk {
                    Text(next.text)
                        .font(.system(size: fontSize * 0.4, weight: .medium))
                        .foregroundStyle(Color(white: 0.4))
                        .lineLimit(1)
                        .position(x: geo.size.width * 0.86, y: midY + fontSize * 1.1)
                }
            }
        }
    }
}

/// Word or phrase with the fixation letter pinned to the horizontal center.
struct ORPWord: View {
    let text: String
    let orp: Int?
    let fontSize: Double

    var body: some View {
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

// MARK: - Chrome

private struct StatusBadge: View {
    @Environment(AppModel.self) private var app
    var body: some View {
        let (color, label) = app.pacingIndicator
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 7, height: 7)
            if !app.engine.isPlaying { Text(label).font(.system(size: 10, weight: .medium)).foregroundStyle(.gray) }
        }
        .opacity(app.engine.isPlaying ? 0.6 : 1)
        .allowsHitTesting(false)
    }
}

private struct ProgressHairline: View {
    var progress: Double
    var body: some View {
        GeometryReader { g in
            Rectangle().fill(Color.white.opacity(0.15))
                .frame(width: g.size.width * min(1, max(0, progress)), height: 2)
                .frame(maxHeight: .infinity, alignment: .bottom)
        }
        .allowsHitTesting(false)
    }
}
