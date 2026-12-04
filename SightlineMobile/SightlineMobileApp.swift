// SPDX-License-Identifier: GPL-3.0-or-later
import SightlineCore
import SwiftUI

/// iOS / iPadOS app (D48). Scripts are plain Markdown files opened from Files or iCloud Drive
/// through the system document browser; the parser, engine and prompter views are shared with macOS.
@main
struct SightlineMobileApp: App {
    @State private var model = MobileModel()

    var body: some Scene {
        DocumentGroup(newDocument: MarkdownScript()) { file in
            ScriptScreen(document: file.$document)
                .environment(model)
        }
    }
}
