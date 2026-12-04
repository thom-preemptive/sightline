// SPDX-License-Identifier: GPL-3.0-or-later
import SightlineCore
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
                    RSVPView(fontSize: a.fontSize)
                } else if app.engine.mode == .prism {
                    PrismView(fontSize: a.fontSize)
                } else {
                    ScrollPrompterView(appearance: a, size: geo.size)
                }
            }
            .scaleEffect(x: a.mirror ? -1 : 1, y: 1)
            .overlay(alignment: .topTrailing) { StatusBadge().padding(8) }
            .overlay(alignment: .bottom) { ProgressHairline(progress: app.engine.progress) }
            .overlay { if !app.engine.isPlaying { ResizeHandles() } }
        }
        .padding(.top, app.prompterTopInset)
        .background(Color.black)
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

    var body: some View {
        let engine = app.engine
        let readY = size.height * appearance.readingLine
        ZStack(alignment: .top) {
            ScrollStrip(
                engine: engine,
                column: ScriptColumn(
                    script: engine.script,
                    fontSize: appearance.fontSize,
                    readUpTo: appearance.dimReadText ? engine.currentWord : -1,
                    width: max(100, size.width * appearance.lineWidth),
                    onFrames: { _ in }
                ),
                readY: readY,
                fontSize: appearance.fontSize
            )
            if appearance.showReadingLine {
                ReadingLineMarker().offset(y: readY - 1)
            }
        }
        .frame(width: size.width, height: size.height, alignment: .top)
        .clipped()
    }
}

/// Hosts the laid-out script once and moves the hosting view each frame.
/// Driving a SwiftUI `.offset` at 120 Hz rebuilt the whole column's display list
/// (~70% CPU on a 5,000-word script); moving an already-rendered view is nearly free.
private struct ScrollStrip: NSViewRepresentable {
    let engine: PlaybackEngine
    let column: ScriptColumn
    let readY: CGFloat
    let fontSize: Double

    func makeNSView(context: Context) -> StripView {
        let v = StripView(column: column)
        v.engine = engine
        return v
    }

    func updateNSView(_ v: StripView, context: Context) {
        v.engine = engine
        v.readY = readY
        v.fontSize = fontSize
        v.update(column: column)
    }

    @MainActor
    final class StripView: NSView {
        private let host: NSHostingView<ScriptColumn>
        private var blockFrames: [Int: CGRect] = [:]
        var readY: CGFloat = 0
        var fontSize: Double = 34
        weak var engine: PlaybackEngine? {
            didSet {
                guard engine !== oldValue else { return }
                engine?.onPositionChange = { [weak self] p in self?.place(p) }
            }
        }

        override var isFlipped: Bool { true }

        init(column: ScriptColumn) {
            host = NSHostingView(rootView: column)
            super.init(frame: .zero)
            wantsLayer = true
            layer?.masksToBounds = true
            host.wantsLayer = true
            addSubview(host)
            update(column: column)
        }

        required init?(coder: NSCoder) { fatalError() }

        func update(column: ScriptColumn) {
            var c = column
            c.onFrames = { [weak self] frames in
                self?.blockFrames = frames
                self?.place(self?.engine?.position ?? 0)
            }
            host.rootView = c
            let size = host.fittingSize
            host.frame = CGRect(x: ((bounds.width - column.width) / 2).rounded(), y: host.frame.origin.y, width: column.width, height: size.height)
            place(engine?.position ?? 0)
        }

        override func layout() {
            super.layout()
            host.frame.origin.x = ((bounds.width - host.frame.width) / 2).rounded()
            place(engine?.position ?? 0)
        }

        private func place(_ position: Double) {
            // Move the subview, not its layer transform: AppKit owns the hosting view's
            // layer and resets the transform on redisplay. Origin-only moves don't relayout.
            let y = (readY - yOffset(for: position)).rounded(.toNearestOrEven)
            if host.frame.origin.y != y { host.setFrameOrigin(NSPoint(x: host.frame.origin.x, y: y)) }
        }

        /// Y of a fractional word position: interpolated through its block's height.
        private func yOffset(for position: Double) -> CGFloat {
            guard let engine else { return 0 }
            let script = engine.script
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
}

/// The laid-out script. Re-renders only when the script, size or current word changes.
struct ScriptColumn: View, Equatable {
    let script: Script
    let fontSize: Double
    let readUpTo: Int
    let width: CGFloat
    var onFrames: ([Int: CGRect]) -> Void

    nonisolated static func == (a: Self, b: Self) -> Bool {
        a.readUpTo == b.readUpTo && a.fontSize == b.fontSize && a.width == b.width && a.script == b.script
    }

    var body: some View {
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
            }
        }
    }
}

// MARK: - PRISM

/// PRISM (D42): previous · current · next on one line. The current word's fixation letter is
/// pinned to the same center point as RSVP; neighbours sit a space away in the same type, grayed.
/// Words keep their identity as they move, so each advance slides the row left.
struct PrismView: View {
    @Environment(AppModel.self) private var app
    var fontSize: Double

    static let red = Color(red: 1, green: 0.23, blue: 0.19)

    var body: some View {
        let engine = app.engine
        let chunk = engine.currentChunk
        let window = PrismWindow.make(script: engine.script, chunk: chunk)
        let words = engine.script.words
        let nsFont = NSFont.systemFont(ofSize: fontSize, weight: .semibold)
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
                    let layout = Self.layout(window: window, words: words, font: nsFont, centerX: cx)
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
    static func layout(window: PrismWindow, words: [ScriptWord], font: NSFont, centerX: CGFloat) -> [Slot] {
        guard let current = window.current else { return [] }
        func width(_ s: String) -> CGFloat { (s as NSString).size(withAttributes: [.font: font]).width }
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

/// Borderless panels get no resize edges, so draw our own while paused (D2).
/// Width changes symmetrically so the strip stays centered under the camera; the top edge stays put.
private struct ResizeHandles: View {
    @Environment(AppModel.self) private var app
    @State private var start: CGRect?
    @State private var hovering = false

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.clear
            HStack(alignment: .bottom) {
                grip(widthSign: -1)
                Spacer()
                Capsule().fill(.white.opacity(hovering ? 0.5 : 0.18)).frame(width: 44, height: 4).padding(.bottom, 4)
                    .gesture(drag(widthSign: 0))
                    .onHover { hovering = $0; ($0 ? NSCursor.resizeUpDown : NSCursor.arrow).set() }
                Spacer()
                grip(widthSign: 1)
            }
        }
    }

    private func grip(widthSign: CGFloat) -> some View {
        Image(systemName: "arrow.up.left.and.arrow.down.right")
            .font(.system(size: 10, weight: .semibold))
            .foregroundStyle(.white.opacity(0.35))
            .rotationEffect(.degrees(widthSign < 0 ? 90 : 0))
            .frame(width: 22, height: 22)
            .contentShape(Rectangle())
            .gesture(drag(widthSign: widthSign))
            .help("Drag to resize the strip")
    }

    private func drag(widthSign: CGFloat) -> some Gesture {
        DragGesture(coordinateSpace: .global)
            .onChanged { v in
                guard let panel = app.prompter.panel else { return }
                if start == nil { start = panel.frame }
                guard let s = start else { return }
                let dw = widthSign * v.translation.width * 2
                let width = max(panel.minSize.width, s.width + dw)
                let height = max(panel.minSize.height, s.height + v.translation.height)
                panel.setFrame(NSRect(x: s.midX - width / 2, y: s.maxY - height, width: width, height: height), display: true)
            }
            .onEnded { _ in
                start = nil
                app.prompter.persistCurrentFrame()
            }
    }
}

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
