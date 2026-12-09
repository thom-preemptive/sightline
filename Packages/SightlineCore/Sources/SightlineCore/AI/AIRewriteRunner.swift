// SPDX-License-Identifier: GPL-3.0-or-later
import Foundation

/// Runs one rewrite with the configured provider: splits text the model can't take in one go,
/// streams each part and cleans the result. Shared by the Mac AI panel and the iOS AI sheet (D69).
public enum AIRewriteRunner {
    public struct Progress: Sendable {
        public let wordsReceived: Int
        public let part: Int
        public let of: Int
        public init(wordsReceived: Int, part: Int, of: Int) { self.wordsReceived = wordsReceived; self.part = part; self.of = of }
    }

    /// The client for `ai`, built up front so configuration errors show before any work starts.
    public static func client(for ai: AISettings) throws -> any AIClient { try ai.makeClient() }

    /// Rewrites `text`. `isSelection` tells the model it's an excerpt, not a whole script.
    public static func run(
        _ text: String,
        isSelection: Bool,
        ai: AISettings,
        instruction: String,
        client: any AIClient,
        progress: @escaping @MainActor (Progress) -> Void
    ) async throws -> String {
        let system = AIRewrite.system(template: ai.library.selected, extra: instruction)
        let pieces = client.maxWordsPerRequest.map { AIRewrite.chunks(text, maxWords: $0) } ?? [text]
        let isExcerpt = isSelection || pieces.count > 1
        var revised: [String] = []
        for (i, piece) in pieces.enumerated() {
            try Task.checkCancellation()
            let part = i + 1, of = pieces.count
            await progress(Progress(wordsReceived: 0, part: part, of: of))
            let out = try await client.complete(system: system, user: AIRewrite.user(text: piece, isExcerpt: isExcerpt)) { n in
                Task { @MainActor in progress(Progress(wordsReceived: n, part: part, of: of)) }
            }
            revised.append(AIRewrite.clean(out, matching: piece))
        }
        return pieces.count == 1 ? revised[0] : AIRewrite.clean(revised.joined(separator: "\n\n"), matching: text)
    }

    /// True for the errors a user cancel produces, which should end quietly.
    public static func isCancellation(_ error: Error) -> Bool {
        if error is CancellationError { return true }
        if let e = error as? URLError, e.code == .cancelled { return true }
        return false
    }
}
