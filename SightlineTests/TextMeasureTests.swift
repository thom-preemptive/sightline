// SPDX-License-Identifier: GPL-3.0-or-later
import AppKit
@testable import SightlineCore
import Testing

/// PRISM used to measure with NSFont; the shared Core Text measure must give the same widths
/// so words land in the same place after the move to SightlineCore.
struct TextMeasureMatchesAppKitTests {
    @Test(arguments: ["Sightline", "teleprompter,", "Wow!", "a", " "])
    func widthsMatchNSFont(_ text: String) {
        let ns = NSFont.systemFont(ofSize: 48, weight: .semibold)
        let expected = (text as NSString).size(withAttributes: [.font: ns]).width
        let actual = TextMeasure.width(of: text, font: TextMeasure.semiboldSystemFont(size: 48))
        #expect(abs(actual - expected) < 0.5, "\(text): \(actual) vs \(expected)")
    }
}
