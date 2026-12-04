// SPDX-License-Identifier: GPL-3.0-or-later
import SightlineCore
import SwiftUI

/// One Markdown script: plain-text editor plus a button that opens the full-screen prompter.
struct ScriptScreen: View {
    @Binding var document: MarkdownScript
    @Environment(MobileModel.self) private var model
    @State private var prompting = false

    var body: some View {
        TextEditor(text: $document.text)
            .font(.system(.body, design: .monospaced))
            .autocorrectionDisabled()
            .scrollDismissesKeyboard(.interactively)
            .padding(.horizontal, 8)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Prompt", systemImage: "play.fill") {
                        model.load(document.text)
                        prompting = true
                    }
                    .disabled(Script.parse(document.text).wordCount == 0)
                }
                ToolbarItem(placement: .status) {
                    Text(summary).font(.footnote).foregroundStyle(.secondary)
                }
            }
            .fullScreenCover(isPresented: $prompting) {
                PrompterScreen().environment(model)
            }
    }

    /// "412 words · about 2:45 at 150 wpm"
    private var summary: String {
        let words = Script.parse(document.text).wordCount
        let wpm = model.settings.s.wpm
        let seconds = Int((Double(words) / wpm * 60).rounded())
        return "\(words) words · about \(seconds / 60):\(String(format: "%02d", seconds % 60)) at \(Int(wpm)) wpm"
    }
}
