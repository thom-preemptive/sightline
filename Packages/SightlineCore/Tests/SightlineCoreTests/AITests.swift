// SPDX-License-Identifier: GPL-3.0-or-later
import Foundation
import Testing
@testable import SightlineCore

struct TemplateLibraryTests {
    @Test func shipsTenBuiltInsWithReadabilityFirst() {
        let lib = TemplateLibrary()
        #expect(lib.templates.count == 10)
        #expect(lib.selected?.builtInID == "readability")
        #expect(Set(lib.templates.compactMap(\.builtInID)).count == 10)
        #expect(Set(lib.templates.map(\.id)).count == 10)
    }

    @Test func builtInIDsAreStableAcrossInstances() {
        #expect(TemplateLibrary().templates.map(\.id) == TemplateLibrary().templates.map(\.id))
    }

    @Test func addGivesUniqueNamesAndSelects() {
        var lib = TemplateLibrary()
        let a = lib.add()
        let b = lib.add()
        #expect(a.name == "New Template")
        #expect(b.name == "New Template 2")
        #expect(lib.selectedID == b.id)
        #expect(!b.isBuiltIn)
    }

    @Test func duplicateInsertsUserCopyAfterOriginal() {
        var lib = TemplateLibrary()
        let src = lib.templates[2]
        let copy = lib.duplicate(src.id)!
        #expect(lib.templates[3].id == copy.id)
        #expect(copy.instruction == src.instruction)
        #expect(copy.name == "\(src.name) Copy")
        #expect(copy.builtInID == nil)
    }

    @Test func deleteMovesSelectionToNeighbour() {
        var lib = TemplateLibrary()
        let doomed = lib.templates[4]
        lib.selectedID = doomed.id
        lib.delete(doomed.id)
        #expect(!lib.templates.contains { $0.id == doomed.id })
        #expect(lib.selectedID == lib.templates[4].id)
    }

    @Test func resetRestoresShippedTextAndKeepsID() {
        var lib = TemplateLibrary()
        var t = lib.templates[1]
        t.name = "Mine"
        t.instruction = "Different"
        lib.update(t)
        #expect(lib.isModified(lib.templates[1]))
        lib.reset(t.id)
        #expect(lib.templates[1].id == t.id)
        #expect(lib.templates[1].name == TemplateLibrary.builtIns[1].name)
        #expect(!lib.isModified(lib.templates[1]))
    }

    @Test func restoreBuiltInsReaddsDeletedAndKeepsUserTemplates() {
        var lib = TemplateLibrary()
        let mine = lib.add(name: "Mine", instruction: "x")
        lib.delete(lib.templates[0].id)
        lib.restoreBuiltIns()
        #expect(lib.templates.compactMap(\.builtInID).count == 10)
        #expect(lib.templates[0].builtInID == "readability")
        #expect(lib.templates.contains { $0.id == mine.id })
    }

    @Test func libraryRoundTripsThroughSettingsJSON() throws {
        var ai = AISettings()
        ai.provider = .openAI
        ai.library.add(name: "Mine", instruction: "x")
        let back = try JSONDecoder().decode(AISettings.self, from: JSONEncoder().encode(ai))
        #expect(back == ai)
        // Older settings blobs without an `ai` key still decode.
        let old = try JSONDecoder().decode(AppSettings.Stored.self, from: Data("{\"wpm\":180}".utf8))
        #expect(old.ai.provider == .apple && old.ai.library.templates.count == 10)
    }
}

struct AIRewriteTests {
    @Test func systemPromptCarriesRulesTemplateAndExtra() {
        let t = PromptTemplate(name: "T", instruction: "Make it punchy.")
        let s = AIRewrite.system(template: t, extra: "  under 2 minutes ")
        #expect(s.contains("<!-- pause -->"))
        #expect(s.contains("Make it punchy."))
        #expect(s.hasSuffix("under 2 minutes"))
        #expect(!AIRewrite.system(template: t, extra: "  ").contains("Additional instruction"))
    }

    @Test func cleanStripsFencesAndPreambleAndKeepsOuterWhitespace() {
        let original = "\nHello there.\n\n"
        #expect(AIRewrite.clean("```markdown\nHi there.\n```", matching: original) == "\nHi there.\n\n")
        #expect(AIRewrite.clean("Here is the revised script:\nHi.", matching: "Hello.") == "Hi.")
        #expect(AIRewrite.clean("Here we go.", matching: "Here we are.") == "Here we go.")
    }

    @Test func chunksSplitAtParagraphsUnderLimit() {
        let p = (1...5).map { i in Array(repeating: "w\(i)", count: 40).joined(separator: " ") }
        let chunks = AIRewrite.chunks(p.joined(separator: "\n\n"), maxWords: 100)
        #expect(chunks.count == 3)
        #expect(chunks[0] == p[0] + "\n\n" + p[1])
        #expect(chunks.joined(separator: "\n\n") == p.joined(separator: "\n\n"))
    }

    @Test func chunksNeverSplitInsideStageDirection() {
        let text = "one two\n\n<!-- slow down\n\nthen smile -->\n\nthree four"
        let chunks = AIRewrite.chunks(text, maxWords: 2)
        #expect(chunks.contains("<!-- slow down\n\nthen smile -->"))
    }

    @Test func resolveRangeUsesHintThenSearchesThenGivesUp() {
        let text = "Alpha beta gamma."
        let hint = NSRange(location: 6, length: 4)
        #expect(AIRewrite.resolveRange(in: text, original: "beta", hint: hint) == hint)
        #expect(AIRewrite.resolveRange(in: "New. " + text, original: "beta", hint: hint) == NSRange(location: 11, length: 4))
        #expect(AIRewrite.resolveRange(in: "Alpha delta.", original: "beta", hint: hint) == nil)
    }

    @Test func cloudDestinationIsNilForLocalEndpoints() {
        var ai = AISettings()
        #expect(ai.cloudDestination == nil)
        ai.provider = .anthropic
        #expect(ai.cloudDestination == "api.anthropic.com")
        ai.provider = .openAI
        ai.openAIBaseURL = "http://localhost:11434/v1"
        #expect(ai.cloudDestination == nil)
        ai.openAIBaseURL = "https://openrouter.ai/api/v1"
        #expect(ai.cloudDestination == "openrouter.ai")
    }
}

/// Echoes the excerpt back in upper case, wrapped in a code fence the runner must strip.
private struct ShoutingClient: AIClient {
    let maxWordsPerRequest: Int?
    func complete(system: String, user: String, progress: @escaping @Sendable (Int) -> Void) async throws -> String {
        // AIRewrite.user is "<label>:\n\n<text>".
        let body = user.split(separator: "\n\n", maxSplits: 1).last.map(String.init) ?? user
        progress(3)
        return "```\n\(body.trimmingCharacters(in: .whitespacesAndNewlines).uppercased())\n```"
    }
}

@MainActor
struct AIRewriteRunnerTests {
    @Test func singleRequestIsCleaned() async throws {
        let out = try await AIRewriteRunner.run("hello there\n", isSelection: true, ai: AISettings(), instruction: "",
                                                client: ShoutingClient(maxWordsPerRequest: nil)) { _ in }
        #expect(out == "HELLO THERE\n")
    }

    @Test func longTextIsSplitAndRejoined() async throws {
        let text = "one two three\n\nfour five six\n\nseven eight nine"
        var parts: Set<Int> = []
        let out = try await AIRewriteRunner.run(text, isSelection: false, ai: AISettings(), instruction: "",
                                                client: ShoutingClient(maxWordsPerRequest: 3)) { p in parts.insert(p.of) }
        #expect(out == "ONE TWO THREE\n\nFOUR FIVE SIX\n\nSEVEN EIGHT NINE")
        #expect(parts == [3])
    }

    @Test func cancellationIsRecognized() {
        #expect(AIRewriteRunner.isCancellation(CancellationError()))
        #expect(AIRewriteRunner.isCancellation(URLError(.cancelled)))
        #expect(!AIRewriteRunner.isCancellation(URLError(.timedOut)))
    }
}
