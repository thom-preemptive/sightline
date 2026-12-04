// SPDX-License-Identifier: GPL-3.0-or-later
import Testing
@testable import SightlineCore

struct ORPTests {
    @Test(arguments: [(1, 0), (2, 1), (5, 1), (6, 2), (9, 2), (10, 3), (13, 3), (14, 4), (30, 4)])
    func letterIndexByLength(length: Int, expected: Int) {
        #expect(ORP.letterIndex(forLength: length) == expected)
    }

    @Test func ignoresSurroundingPunctuation() {
        #expect(ORP.characterIndex(in: "Hello") == 1)
        #expect(ORP.characterIndex(in: "Hello,") == 1)
        #expect(ORP.characterIndex(in: "\"Hello\"") == 2)
        #expect(ORP.characterIndex(in: "a") == 0)
    }

    @Test func noLettersHasNoORP() {
        #expect(ORP.characterIndex(in: "—") == nil)
        #expect(ORP.characterIndex(in: "") == nil)
    }
}
