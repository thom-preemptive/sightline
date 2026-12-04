// SPDX-License-Identifier: GPL-3.0-or-later
import SightlineCore
import SwiftUI
import UIKit

/// iOS counterpart of the Mac `ScrollStrip`: renders the script column once and moves the hosting
/// view each frame, which is far cheaper than a SwiftUI `.offset` animated at display rate.
struct ScrollStripIOS: UIViewRepresentable {
    let engine: PlaybackEngine
    let column: ScriptColumn
    let readY: CGFloat
    let fontSize: Double

    func makeUIView(context: Context) -> StripView {
        let v = StripView(column: column)
        v.engine = engine
        return v
    }

    func updateUIView(_ v: StripView, context: Context) {
        v.engine = engine
        v.readY = readY
        v.fontSize = fontSize
        v.update(column: column)
    }

    @MainActor
    final class StripView: UIView {
        private let host: UIHostingController<ScriptColumn>
        private var blockFrames: [Int: CGRect] = [:]
        private var columnWidth: CGFloat = 0
        var readY: CGFloat = 0
        var fontSize: Double = 34
        weak var engine: PlaybackEngine? {
            didSet {
                guard engine !== oldValue else { return }
                engine?.onPositionChange = { [weak self] p in self?.place(p) }
            }
        }

        init(column: ScriptColumn) {
            host = UIHostingController(rootView: column)
            super.init(frame: .zero)
            clipsToBounds = true
            backgroundColor = .clear
            host.view.backgroundColor = .clear
            host.sizingOptions = []
            addSubview(host.view)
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
            columnWidth = column.width
            let size = host.sizeThatFits(in: CGSize(width: column.width, height: .greatestFiniteMagnitude))
            host.view.frame = CGRect(x: ((bounds.width - column.width) / 2).rounded(), y: host.view.frame.origin.y,
                                     width: column.width, height: size.height)
            place(engine?.position ?? 0)
        }

        override func layoutSubviews() {
            super.layoutSubviews()
            host.view.frame.origin.x = ((bounds.width - columnWidth) / 2).rounded()
            place(engine?.position ?? 0)
        }

        private func place(_ position: Double) {
            guard let engine else { return }
            let offset = ScrollGeometry.yOffset(for: position, script: engine.script, blockFrames: blockFrames, fontSize: fontSize)
            let y = (readY - offset).rounded(.toNearestOrEven)
            if host.view.frame.origin.y != y { host.view.frame.origin.y = y }
        }
    }
}
