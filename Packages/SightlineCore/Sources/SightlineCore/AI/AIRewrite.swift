// SPDX-License-Identifier: GPL-3.0-or-later
import Foundation

/// Builds the request text for a rewrite and cleans up what comes back (D46, D47). Pure functions.
public enum AIRewrite {
    /// Fixed rules sent with every template so Markdown and stage directions survive.
    public static let systemRules = """
    You edit scripts that a person will read aloud from a teleprompter.
    Rules:
    - Return only the revised script text. No preamble, no explanation, no notes, no code fences.
    - Keep the Markdown structure: headings, lists, emphasis and blank lines between paragraphs.
    - Keep every HTML comment such as <!-- pause --> exactly as written and in the same place. \
    These are stage directions for the speaker and are never read aloud.
    - Do not add facts, numbers, names or claims that are not in the text.
    - If you are given an excerpt, return only the revised excerpt.
    """

    public static func system(template: PromptTemplate?, extra: String) -> String {
        var parts = [systemRules]
        if let t = template, !t.instruction.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            parts.append("Task:\n" + t.instruction)
        }
        let extra = extra.trimmingCharacters(in: .whitespacesAndNewlines)
        if !extra.isEmpty { parts.append("Additional instruction from the speaker:\n" + extra) }
        return parts.joined(separator: "\n\n")
    }

    public static func user(text: String, isExcerpt: Bool) -> String {
        let label = isExcerpt ? "Excerpt to revise" : "Script to revise"
        return "\(label):\n\n\(text)"
    }

    /// Strips a wrapping code fence or a leading "Here is…:" line that models sometimes add, and
    /// keeps the original's leading/trailing whitespace so a selection splices back cleanly.
    public static func clean(_ output: String, matching original: String) -> String {
        var s = output.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("```") {
            var lines = s.components(separatedBy: "\n")
            lines.removeFirst()
            if lines.last?.trimmingCharacters(in: .whitespaces).hasPrefix("```") == true { lines.removeLast() }
            s = lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let first = s.components(separatedBy: "\n").first,
           first.lowercased().hasPrefix("here") && first.hasSuffix(":") && !original.lowercased().hasPrefix("here") {
            s = String(s.dropFirst(first.count)).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        let lead = original.prefix { $0.isWhitespace || $0.isNewline }
        let trail = String(original.reversed().prefix { $0.isWhitespace || $0.isNewline }.reversed())
        return lead + s + trail
    }

    /// Splits text at blank lines into pieces of at most `maxWords` words, for models with a small
    /// context (Apple's on-device model). Never splits inside a paragraph or an HTML comment.
    public static func chunks(_ text: String, maxWords: Int) -> [String] {
        let paragraphs = splitParagraphs(text)
        var out: [String] = []
        var current: [String] = []
        var count = 0
        for p in paragraphs {
            let n = p.split(whereSeparator: \.isWhitespace).count
            if !current.isEmpty && count + n > maxWords {
                out.append(current.joined(separator: "\n\n"))
                current = []
                count = 0
            }
            current.append(p)
            count += n
        }
        if !current.isEmpty { out.append(current.joined(separator: "\n\n")) }
        return out
    }

    private static func splitParagraphs(_ text: String) -> [String] {
        var result: [String] = []
        var buf: [String] = []
        var inComment = false
        for line in text.components(separatedBy: "\n") {
            let wasInComment = inComment
            inComment = commentState(after: line, startingIn: inComment)
            if line.trimmingCharacters(in: .whitespaces).isEmpty && !wasInComment {
                if !buf.isEmpty { result.append(buf.joined(separator: "\n")); buf = [] }
            } else {
                buf.append(line)
            }
        }
        if !buf.isEmpty { result.append(buf.joined(separator: "\n")) }
        return result
    }

    /// Whether an HTML comment is still open at the end of `line`.
    private static func commentState(after line: String, startingIn open: Bool) -> Bool {
        var open = open
        var rest = Substring(line)
        while true {
            let token = open ? "-->" : "<!--"
            guard let r = rest.range(of: token) else { return open }
            open.toggle()
            rest = rest[r.upperBound...]
        }
    }

    /// Where to apply an accepted rewrite. The user may have kept typing while the model worked, so
    /// the original range is used only if it still holds the original text; otherwise the original
    /// text is searched for. Nil means it no longer exists and the proposal can't be applied.
    public static func resolveRange(in text: String, original: String, hint: NSRange) -> NSRange? {
        let ns = text as NSString
        if NSMaxRange(hint) <= ns.length, ns.substring(with: hint) == original { return hint }
        let r = ns.range(of: original)
        return r.location == NSNotFound ? nil : r
    }
}
