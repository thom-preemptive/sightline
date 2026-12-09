// SPDX-License-Identifier: GPL-3.0-or-later
import Foundation
import Testing
@testable import Sightline
import SightlineCore

@MainActor
struct DocumentTests {
    let dir: URL

    init() throws {
        dir = FileManager.default.temporaryDirectory.appendingPathComponent("sightline-tests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    }

    func file(_ text: String) throws -> URL {
        let url = dir.appendingPathComponent("\(UUID().uuidString).md")
        try text.write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    /// Atomic replace, like most editors.
    func externalSave(_ url: URL, _ text: String) throws {
        let tmp = url.appendingPathExtension("tmp")
        try text.write(to: tmp, atomically: false, encoding: .utf8)
        _ = try FileManager.default.replaceItemAt(url, withItemAt: tmp)
    }

    func settle() async { try? await Task.sleep(for: .milliseconds(700)) }

    @Test func saveWritesBackToOriginalFile() throws {
        let url = try file("one")
        let doc = try ScriptDocument.open(url)
        doc.text = "two"
        #expect(doc.isDirty)
        try doc.save()
        #expect(!doc.isDirty)
        #expect(try String(contentsOf: url, encoding: .utf8) == "two")
    }

    @Test func cleanDocumentReloadsExternalEdit() async throws {
        let url = try file("original")
        let doc = try ScriptDocument.open(url)
        try externalSave(url, "changed elsewhere")
        await settle()
        #expect(doc.text == "changed elsewhere")
        #expect(!doc.isDirty)
        #expect(doc.conflictText == nil)
    }

    @Test func dirtyDocumentGetsConflictNotOverwrite() async throws {
        let url = try file("original")
        let doc = try ScriptDocument.open(url)
        doc.text = "my edit"
        try externalSave(url, "their edit")
        await settle()
        #expect(doc.text == "my edit")
        #expect(doc.conflictText == "their edit")
        doc.takeTheirs()
        #expect(doc.text == "their edit")
        #expect(!doc.isDirty)
    }

    @Test func ownSaveIsNotAConflict() async throws {
        let url = try file("a")
        let doc = try ScriptDocument.open(url)
        doc.text = "b"
        try doc.save()
        await settle()
        #expect(doc.conflictText == nil)
        #expect(doc.text == "b")
    }

    @Test func removeKeepsFileAndSelectsNeighbor() throws {
        let store = DocumentStore()
        let a = try file("a"), b = try file("b")
        store.open(a)
        store.open(b)
        #expect(store.documents.count == 2)
        store.remove(store.active!)
        #expect(store.documents.count == 1)
        #expect(store.active?.url == a)
        #expect(FileManager.default.fileExists(atPath: b.path))
    }

    @Test func openingSameFileTwiceSelectsExisting() throws {
        let store = DocumentStore()
        let a = try file("a")
        store.open(a)
        store.open(a)
        #expect(store.documents.count == 1)
    }

    @Test func sessionRoundTrip() throws {
        let defaults = UserDefaults(suiteName: "sightline-tests-\(UUID().uuidString)")!
        let store = DocumentStore()
        let a = try file("a"), b = try file("b")
        store.open(a)
        store.open(b)
        store.documents[0].position = 12
        store.activeID = store.documents[0].id
        store.saveSession(defaults: defaults)

        let restored = DocumentStore()
        restored.restoreSession(defaults: defaults)
        #expect(restored.documents.map(\.url.lastPathComponent) == [a.lastPathComponent, b.lastPathComponent])
        #expect(restored.documents[0].position == 12)
        #expect(restored.active?.url.lastPathComponent == a.lastPathComponent)
    }
}

@MainActor
struct EngineTests {
    func engine(_ md: String) -> PlaybackEngine {
        let e = PlaybackEngine(settings: AppSettings(defaults: UserDefaults(suiteName: "sightline-tests-\(UUID().uuidString)")!))
        e.load(Script.parse(md))
        return e
    }

    @Test func liveEditKeepsPosition() {
        let e = engine("one two three four five six")
        e.seek(to: 4)
        e.load(Script.parse("one two three four five six seven"))
        #expect(e.position == 4)
    }

    @Test func positionClampedWhenTextShrinks() {
        let e = engine("one two three four five six")
        e.seek(to: 5)
        e.load(Script.parse("one two"))
        #expect(e.position == 2)
    }

    @Test func modeSwitchPreservesWordIndex() {
        let e = engine("Look them in the eye. Read every word.")
        e.seek(to: 5)
        e.setMode(.rsvp)
        #expect(e.currentChunk?.wordRange.contains(5) == true)
        e.step(1)
        let start = e.currentChunk!.wordRange.lowerBound
        e.setMode(.scroll)
        #expect(Int(e.position) == start)
    }

    @Test func stepMovesByParagraph() {
        let e = engine("First para here.\n\nSecond para.\n\nThird.")
        e.step(1)
        #expect(e.position == 3)
        e.step(1)
        #expect(e.position == 5)
        e.step(-1)   // at block start → previous block
        #expect(e.position == 3)
    }
}
