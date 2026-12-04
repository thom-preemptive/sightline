// SPDX-License-Identifier: GPL-3.0-or-later

/// Optimal Recognition Point: the letter the eye should fixate on in RSVP mode (DECISIONS D14).
public enum ORP {
    /// Fixation index within the word's letters (0-based), by length:
    /// 1→0, 2–5→1, 6–9→2, 10–13→3, 14+→4.
    public static func letterIndex(forLength length: Int) -> Int {
        switch length {
        case ..<2: 0
        case 2...5: 1
        case 6...9: 2
        case 10...13: 3
        default: 4
        }
    }

    /// Character offset of the ORP in `word`, ignoring leading/trailing punctuation
    /// (so `"Hello,"` and `"Hello"` fixate on the same letter).
    public static func characterIndex(in word: String) -> Int? {
        let chars = Array(word)
        guard let first = chars.firstIndex(where: { $0.isLetter || $0.isNumber }),
              let last = chars.lastIndex(where: { $0.isLetter || $0.isNumber }) else { return nil }
        let core = last - first + 1
        return first + letterIndex(forLength: core)
    }
}
