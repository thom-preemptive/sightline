// SPDX-License-Identifier: GPL-3.0-or-later
import Foundation

/// Inline emphasis carried by a word (D11).
public struct WordStyle: OptionSet, Hashable, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let bold = WordStyle(rawValue: 1 << 0)
    public static let italic = WordStyle(rawValue: 1 << 1)
}

public struct ScriptWord: Hashable, Sendable {
    /// Display text, punctuation attached ("eye.").
    public let text: String
    /// Global word index: the shared position for Scroll and RSVP (D13).
    public let index: Int
    public let style: WordStyle
    /// 0-based line in the Markdown source, for jump-to-editor (D9).
    public let line: Int
    /// Lowercased letters/digits only, used for speech alignment.
    public var normalized: String { Script.normalize(text) }
}

public enum BlockKind: Hashable, Sendable {
    case heading(level: Int)
    case paragraph
    case listItem
    /// HTML comment: shown dimmed, never read aloud, has no word indexes.
    case stageDirection(String)
}

public struct ScriptBlock: Identifiable, Hashable, Sendable {
    public let id: Int
    public let kind: BlockKind
    public let words: [ScriptWord]
    public let line: Int

    public var wordRange: Range<Int>? {
        guard let first = words.first, let last = words.last else { return nil }
        return first.index..<(last.index + 1)
    }
}

/// A Markdown document reduced to what a presenter reads (D11).
public struct Script: Hashable, Sendable {
    public let blocks: [ScriptBlock]
    public let words: [ScriptWord]

    public static let empty = Script(blocks: [], words: [])

    public var wordCount: Int { words.count }

    /// Index of the block containing `wordIndex`, else the next block with words.
    public func blockIndex(containing wordIndex: Int) -> Int? {
        blocks.firstIndex { block in
            guard let r = block.wordRange else { return false }
            return r.contains(wordIndex) || r.lowerBound > wordIndex
        }
    }

    public static func normalize(_ s: String) -> String {
        String(s.lowercased().unicodeScalars.filter { CharacterSet.alphanumerics.contains($0) }.map(Character.init))
    }

    // MARK: - Parsing

    public static func parse(_ markdown: String) -> Script {
        var parser = Parser()
        parser.run(markdown)
        return Script(blocks: parser.blocks, words: parser.blocks.flatMap(\.words))
    }

    private struct Parser {
        var blocks: [ScriptBlock] = []
        var pending: [(String, WordStyle, Int)] = []
        var pendingKind: BlockKind = .paragraph
        var pendingLine = 0
        var wordIndex = 0
        var bold = false
        var italic = false

        mutating func run(_ markdown: String) {
            let lines = markdown.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n")
            var inFence = false
            var comment: String?

            for (lineNo, raw) in lines.enumerated() {
                var line = raw
                let trimmed = line.trimmingCharacters(in: .whitespaces)

                if comment == nil, trimmed.hasPrefix("```") || trimmed.hasPrefix("~~~") {
                    flush(); inFence.toggle(); continue
                }
                if inFence { continue }

                // HTML comments → stage directions; may span lines and sit mid-paragraph.
                var textParts: [String] = []
                while !line.isEmpty {
                    if comment != nil {
                        if let end = line.range(of: "-->") {
                            comment! += " " + line[..<end.lowerBound]
                            flush()
                            addStage(comment!, line: lineNo)
                            comment = nil
                            line = String(line[end.upperBound...])
                        } else {
                            comment! += " " + line
                            line = ""
                        }
                    } else if let start = line.range(of: "<!--") {
                        textParts.append(String(line[..<start.lowerBound]))
                        handleText(textParts.joined(), lineNo: lineNo, continuing: true)
                        textParts = []
                        comment = ""
                        line = String(line[start.upperBound...])
                    } else {
                        textParts.append(line)
                        line = ""
                    }
                }
                if comment != nil { continue }
                handleText(textParts.joined(), lineNo: lineNo, continuing: false)
            }
            if let c = comment { flush(); addStage(c, line: lines.count - 1) }
            flush()
        }

        mutating func addStage(_ text: String, line: Int) {
            let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !t.isEmpty else { return }
            blocks.append(ScriptBlock(id: blocks.count, kind: .stageDirection(t), words: [], line: line))
        }

        mutating func handleText(_ text: String, lineNo: Int, continuing: Bool) {
            var line = text
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty {
                if !continuing { flush() }
                return
            }
            // Horizontal rule.
            if trimmed.count >= 3, Set(trimmed.replacingOccurrences(of: " ", with: "")).count == 1,
               let c = trimmed.first, "-*_".contains(c) {
                flush(); return
            }
            // Heading.
            if let m = trimmed.firstMatch(of: /^(#{1,6})\s+(.*)$/) {
                flush()
                startBlock(.heading(level: m.1.count), line: lineNo)
                addInline(String(m.2).replacing(/\s+#+\s*$/, with: ""), line: lineNo)
                flush()
                return
            }
            // List item.
            if let m = trimmed.firstMatch(of: /^(?:[-*+]|\d+[.)])\s+(?:\[[ xX]\]\s+)?(.*)$/) {
                flush()
                startBlock(.listItem, line: lineNo)
                addInline(String(m.1), line: lineNo)
                return
            }
            // Blockquote marker.
            if let m = trimmed.firstMatch(of: /^>+\s?(.*)$/) { line = String(m.1) }
            if pending.isEmpty { startBlock(.paragraph, line: lineNo) }
            addInline(line, line: lineNo)
        }

        mutating func startBlock(_ kind: BlockKind, line: Int) {
            pendingKind = kind
            pendingLine = line
            bold = false
            italic = false
        }

        mutating func addInline(_ text: String, line: Int) {
            var s = text
            s.replace(/!\[[^\]]*\]\([^)]*\)/, with: "")                     // images
            s.replace(/\[([^\]]+)\]\([^)]*\)/) { String($0.1) }               // links → text
            s.replace(/\[\[([^\]]+)\]\]/) { String($0.1) }                    // wiki links → text
            s.replace(/<https?:[^>]+>/, with: "")                             // autolinks
            s.replace(/`([^`]*)`/) { String($0.1) }                           // inline code → text
            s.replace(/<[^>]+>/, with: "")                                    // stray HTML tags

            for token in s.split(whereSeparator: \.isWhitespace) {
                var t = Substring(token)
                var opensBold = false, opensItalic = false, closesBold = false, closesItalic = false
                if t.hasPrefix("**") || t.hasPrefix("__") { opensBold = true; t = t.dropFirst(2) }
                if t.hasPrefix("*") || t.hasPrefix("_") { opensItalic = true; t = t.dropFirst() }
                if t.hasSuffix("**") || t.hasSuffix("__") { closesBold = true; t = t.dropLast(2) }
                if t.hasSuffix("*") || t.hasSuffix("_") { closesItalic = true; t = t.dropLast() }
                // Emphasis closed before trailing punctuation: "**word**,"
                if let m = t.firstMatch(of: /^(.*?)(\*\*|__|\*|_)([.,;:!?)"']+)$/) {
                    if m.2.count == 2 { closesBold = true } else { closesItalic = true }
                    t = Substring(String(m.1) + m.3)
                }
                if opensBold { bold = true }
                if opensItalic { italic = true }
                var style: WordStyle = []
                if bold { style.insert(.bold) }
                if italic { style.insert(.italic) }
                let word = String(t).replacingOccurrences(of: "\\", with: "")
                if !word.isEmpty, word.contains(where: { !"*_~".contains($0) }) {
                    pending.append((word.replacingOccurrences(of: "~~", with: ""), style, line))
                }
                if closesBold { bold = false }
                if closesItalic { italic = false }
            }
        }

        mutating func flush() {
            guard !pending.isEmpty else { return }
            var words: [ScriptWord] = []
            for (text, style, line) in pending {
                words.append(ScriptWord(text: text, index: wordIndex, style: style, line: line))
                wordIndex += 1
            }
            blocks.append(ScriptBlock(id: blocks.count, kind: pendingKind, words: words, line: pendingLine))
            pending = []
            pendingKind = .paragraph
        }
    }
}
