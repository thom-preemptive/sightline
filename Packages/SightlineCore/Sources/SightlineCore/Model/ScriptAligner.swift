// SPDX-License-Identifier: GPL-3.0-or-later
import Foundation

/// Matches recently spoken words to the script to find where the presenter is (D5).
public struct ScriptAligner: Sendable {
    public struct Match: Equatable, Sendable {
        /// Index of the next word to be read.
        public let nextIndex: Int
        /// 0…1 share of the spoken tail that matched.
        public let confidence: Double
    }

    public let words: [String]
    public var tailLength = 6
    public var lookBehind = 12
    public var lookAhead = 60
    public var minConfidence = 0.5

    public init(script: Script) { words = script.words.map(\.normalized) }
    public init(words: [String]) { self.words = words.map(Script.normalize) }

    /// - Parameters:
    ///   - spoken: recent recognized words (already normalized or raw), oldest first.
    ///   - position: current best guess of the next word index.
    public func align(spoken: [String], near position: Int) -> Match? {
        let tail = Array(spoken.map(Script.normalize).filter { !$0.isEmpty }.suffix(tailLength))
        guard !tail.isEmpty, !words.isEmpty else { return nil }
        // A single spoken word is too ambiguous unless it's long.
        if tail.count == 1, tail[0].count < 5 { return nil }

        let lo = max(0, position - lookBehind)
        let hi = min(words.count - 1, position + lookAhead)
        guard lo <= hi else { return nil }

        var best: (end: Int, score: Double)?
        let maxScore = tail.indices.reduce(0.0) { $0 + weight($1, of: tail.count) }

        for end in lo...hi {
            var score = 0.0
            // Walk the spoken tail backwards against the script, allowing one skipped
            // or inserted word so a stumble doesn't break the match.
            var s = tail.count - 1, w = end, slack = 1
            while s >= 0, w >= 0 {
                let sim = similarity(tail[s], words[w])
                if sim > 0 {
                    score += sim * weight(s, of: tail.count)
                    s -= 1; w -= 1
                } else if slack > 0, s > 0, similarity(tail[s - 1], words[w]) > 0 {
                    slack -= 1; s -= 1             // extra spoken word (ad-lib / filler)
                } else if slack > 0, w > 0, similarity(tail[s], words[w - 1]) > 0 {
                    slack -= 1; w -= 1             // skipped script word
                } else {
                    s -= 1; w -= 1
                }
            }
            // The last spoken word must match for this end to count.
            guard similarity(tail[tail.count - 1], words[end]) > 0 else { continue }
            let distancePenalty = Double(abs(end - position)) * 0.002
            let adjusted = score - distancePenalty
            if best == nil || adjusted > best!.score { best = (end, adjusted) }
        }
        guard let b = best else { return nil }
        let confidence = min(1, max(0, b.score / maxScore))
        guard confidence >= minConfidence else { return nil }
        return Match(nextIndex: b.end + 1, confidence: confidence)
    }

    /// More recent words weigh more.
    private func weight(_ i: Int, of n: Int) -> Double { 0.5 + Double(i + 1) / Double(n) }

    /// 1 for equal, partial for near-equal (recognizer spelling drift), else 0.
    public func similarity(_ a: String, _ b: String) -> Double {
        if a == b { return 1 }
        guard a.count >= 4, b.count >= 4 else { return 0 }
        if a.hasPrefix(b) || b.hasPrefix(a) { return 0.8 }
        let d = Self.editDistance(a, b)
        let ratio = 1 - Double(d) / Double(max(a.count, b.count))
        return ratio >= 0.75 ? ratio : 0
    }

    /// Optimal string alignment distance (Levenshtein + adjacent transpositions,
    /// which recognizers and typists both produce: "reveiw").
    public static func editDistance(_ a: String, _ b: String) -> Int {
        let a = Array(a), b = Array(b)
        if a.isEmpty { return b.count }
        if b.isEmpty { return a.count }
        var d = Array(repeating: Array(repeating: 0, count: b.count + 1), count: a.count + 1)
        for i in 0...a.count { d[i][0] = i }
        for j in 0...b.count { d[0][j] = j }
        for i in 1...a.count {
            for j in 1...b.count {
                let cost = a[i - 1] == b[j - 1] ? 0 : 1
                d[i][j] = min(d[i - 1][j] + 1, d[i][j - 1] + 1, d[i - 1][j - 1] + cost)
                if i > 1, j > 1, a[i - 1] == b[j - 2], a[i - 2] == b[j - 1] {
                    d[i][j] = min(d[i][j], d[i - 2][j - 2] + 1)
                }
            }
        }
        return d[a.count][b.count]
    }
}
