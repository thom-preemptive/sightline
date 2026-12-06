// SPDX-License-Identifier: GPL-3.0-or-later
import Foundation

/// A saved instruction for the AI script assist (D70). The selected template is the instruction
/// sent to the model; `builtInID` marks one of the shipped templates so it can be reset.
public struct PromptTemplate: Codable, Hashable, Identifiable, Sendable {
    public var id = UUID()
    public var name: String
    public var instruction: String
    public var builtInID: String?

    public var isBuiltIn: Bool { builtInID != nil }

    public init(id: UUID = UUID(), name: String, instruction: String, builtInID: String? = nil) {
        self.id = id
        self.name = name
        self.instruction = instruction
        self.builtInID = builtInID
    }
}

/// The user's template list. Pure value type so editing rules are unit-testable.
public struct TemplateLibrary: Codable, Hashable, Sendable {
    public var templates: [PromptTemplate]
    public var selectedID: UUID?

    public init(templates: [PromptTemplate] = TemplateLibrary.builtIns, selectedID: UUID? = nil) {
        self.templates = templates
        self.selectedID = selectedID ?? templates.first?.id
    }

    /// Selected template, falling back to the first one.
    public var selected: PromptTemplate? {
        templates.first { $0.id == selectedID } ?? templates.first
    }

    @discardableResult
    public mutating func add(name: String = "New Template", instruction: String = "") -> PromptTemplate {
        let t = PromptTemplate(name: uniqueName(name), instruction: instruction)
        templates.append(t)
        selectedID = t.id
        return t
    }

    /// Copies a template right after the original. The copy is a user template, never a built-in.
    @discardableResult
    public mutating func duplicate(_ id: UUID) -> PromptTemplate? {
        guard let i = templates.firstIndex(where: { $0.id == id }) else { return nil }
        let src = templates[i]
        let copy = PromptTemplate(name: uniqueName("\(src.name) Copy"), instruction: src.instruction)
        templates.insert(copy, at: i + 1)
        selectedID = copy.id
        return copy
    }

    public mutating func delete(_ id: UUID) {
        guard let i = templates.firstIndex(where: { $0.id == id }) else { return }
        templates.remove(at: i)
        if selectedID == id { selectedID = templates.isEmpty ? nil : templates[min(i, templates.count - 1)].id }
    }

    public mutating func update(_ t: PromptTemplate) {
        guard let i = templates.firstIndex(where: { $0.id == t.id }) else { return }
        templates[i] = t
    }

    /// Restores one built-in's shipped name and text, keeping its position and ID.
    public mutating func reset(_ id: UUID) {
        guard let i = templates.firstIndex(where: { $0.id == id }),
              let bid = templates[i].builtInID,
              let shipped = Self.builtIns.first(where: { $0.builtInID == bid }) else { return }
        templates[i].name = shipped.name
        templates[i].instruction = shipped.instruction
    }

    /// Resets every built-in and re-adds any that were deleted. User templates are kept.
    public mutating func restoreBuiltIns() {
        for shipped in Self.builtIns {
            if let i = templates.firstIndex(where: { $0.builtInID == shipped.builtInID }) {
                templates[i].name = shipped.name
                templates[i].instruction = shipped.instruction
            } else {
                let at = Self.builtIns.firstIndex(of: shipped).map { min($0, templates.count) } ?? templates.count
                templates.insert(PromptTemplate(name: shipped.name, instruction: shipped.instruction, builtInID: shipped.builtInID), at: at)
            }
        }
        if selected == nil { selectedID = templates.first?.id }
    }

    public func isModified(_ t: PromptTemplate) -> Bool {
        guard let bid = t.builtInID, let shipped = Self.builtIns.first(where: { $0.builtInID == bid }) else { return false }
        return shipped.name != t.name || shipped.instruction != t.instruction
    }

    private func uniqueName(_ base: String) -> String {
        let names = Set(templates.map(\.name))
        guard names.contains(base) else { return base }
        var n = 2
        while names.contains("\(base) \(n)") { n += 1 }
        return "\(base) \(n)"
    }
}

extension TemplateLibrary {
    /// The ten shipped templates (D70). IDs are fixed so built-ins survive renames and app updates.
    public static let builtIns: [PromptTemplate] = [
        b("readability", "Teleprompter readability", """
        Make this script easy to read aloud from a teleprompter. Use short sentences and plain, \
        conversational words. Break long sentences at natural breath points. Replace hard-to-say \
        phrases, tongue twisters and dense jargon. Spell out symbols, abbreviations and numbers the \
        way they should be spoken where that helps. Keep the speaker's meaning, facts, voice and order.
        """),
        b("business", "Business presentation", """
        Polish this as a business presentation delivered by a confident speaker. Lead each section \
        with its main point, keep one idea per paragraph, and make transitions between sections \
        explicit. Prefer concrete numbers and outcomes over adjectives. Remove filler and hedging. \
        Keep it professional but human, and keep every fact as given.
        """),
        b("sales", "Sales call", """
        Rewrite this for a live sales call. Make it sound natural and conversational, not scripted. \
        Focus on the customer's problem and the outcome they get, not features. Keep sentences short \
        enough to say in one breath, add natural pause points for the listener to respond, and end \
        with a clear, low-pressure next step. Do not invent claims, prices or customer names.
        """),
        b("keynote", "Keynote / conference talk", """
        Shape this into a keynote talk for a live audience. Open with a strong hook, build toward \
        one memorable idea, and use vivid, concrete language and short punchy lines for emphasis. \
        Mark natural pauses with paragraph breaks. Keep the speaker's stories and facts; do not add \
        new anecdotes or statistics.
        """),
        b("investor", "Investor pitch", """
        Tighten this into an investor pitch. Make the problem, solution, market, traction, business \
        model, team and ask easy to follow, in a clear order. Be crisp and specific, cut hype words, \
        and keep every number exactly as given. Do not invent metrics or claims.
        """),
        b("video", "Video / YouTube", """
        Rewrite this for a talking-head video. Hook the viewer in the first two sentences, speak \
        directly to one person ("you"), keep energy high with short sentences, and cut anything that \
        doesn't earn its time. Keep the facts and structure, and end with a clear call to action if \
        the script has one.
        """),
        b("webinar", "Webinar / training", """
        Rewrite this for a webinar or training session. Explain one step at a time, signpost what is \
        coming and recap what was covered, and define terms the first time they appear. Keep a warm, \
        patient tone. Keep every instruction and fact accurate and in order.
        """),
        b("allhands", "Internal all-hands / announcement", """
        Rewrite this as an internal announcement delivered to colleagues. Be direct about what is \
        changing, why, and what it means for people. Use plain, honest language, avoid corporate \
        jargon, and acknowledge concerns where the script raises them. Keep all facts, dates and names.
        """),
        b("press", "Press statement / crisis communication", """
        Rewrite this as a spoken press statement. Be calm, clear and precise. Lead with the key facts, \
        state what is being done, and avoid speculation, blame and loaded words. Keep sentences short \
        and quotable. Do not add, remove or soften any fact, number or commitment.
        """),
        b("tighten", "Tighten to time", """
        Shorten this script by about 20% so it fits a tighter time slot. Remove repetition, filler \
        and secondary detail first, and keep the key points, facts, structure and the speaker's \
        voice. If the instruction below gives a target length or time, aim for that instead.
        """),
    ]

    private static func b(_ id: String, _ name: String, _ text: String) -> PromptTemplate {
        // Deterministic UUIDs keep a fresh library's selection stable across launches.
        var hasher = [UInt8](repeating: 0, count: 16)
        for (i, byte) in id.utf8.enumerated() { hasher[i % 16] = hasher[i % 16] &+ byte &* UInt8(i % 7 + 1) }
        let uuid = UUID(uuid: (hasher[0], hasher[1], hasher[2], hasher[3], hasher[4], hasher[5], hasher[6], hasher[7],
                               hasher[8], hasher[9], hasher[10], hasher[11], hasher[12], hasher[13], hasher[14], hasher[15]))
        return PromptTemplate(id: uuid, name: name, instruction: text, builtInID: id)
    }
}
