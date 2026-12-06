// SPDX-License-Identifier: GPL-3.0-or-later
import Carbon.HIToolbox
import SightlineCore
import Testing

/// Core stores default bindings as raw macOS key codes; make sure they still match Carbon's.
struct HotKeyDefaultsTests {
    @Test func defaultKeyCodesMatchCarbon() {
        let expected: [HotKeyAction: Int] = [
            .playPause: kVK_Space, .faster: kVK_UpArrow, .slower: kVK_DownArrow,
            .biggerText: kVK_ANSI_Equal, .smallerText: kVK_ANSI_Minus, .toggleMode: kVK_ANSI_M,
            .stepForward: kVK_RightArrow, .stepBack: kVK_LeftArrow, .togglePrompter: kVK_ANSI_P,
        ]
        #expect(Set(HotKeyAction.defaults.keys) == Set(HotKeyAction.allCases))
        for (action, code) in expected { #expect(HotKeyAction.defaults[action]?.keyCode == UInt32(code), "\(action)") }
    }
}
