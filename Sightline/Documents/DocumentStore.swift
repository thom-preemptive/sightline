// SPDX-License-Identifier: GPL-3.0-or-later
import SightlineCore
import AppKit
import Observation
import UniformTypeIdentifiers

/// One Markdown file in the session list. The file stays where it lives on disk (D7).
@MainActor @Observable
final class ScriptDocument: Identifiable {
    let id = UUID()
    private(set) var url: URL
    /// Editor buffer.
    var text: String { didSet { if text != oldValue { onTextChange?(self) } } }
    /// Last text known to be on disk.
    private(set) var savedText: String
    /// Disk changed while the buffer had unsaved edits: keep-mine / take-theirs (D19).
    private(set) var conflictText: String?
    /// Saved reading position (word index) for session restore.
    var position: Double = 0
    private(set) var missing = false

    @ObservationIgnored var onTextChange: ((ScriptDocument) -> Void)?
    @ObservationIgnored private var watcher: FileWatcher?
    @ObservationIgnored private var bookmark: Data?

    var isDirty: Bool { text != savedText }
    var name: String { url.deletingPathExtension().lastPathComponent }

    init(url: URL, text: String, bookmark: Data?) {
        self.url = url
        self.text = text
        self.savedText = text
        self.bookmark = bookmark
        startWatching()
    }

    static func open(_ url: URL) throws -> ScriptDocument {
        let text = try String(contentsOf: url, encoding: .utf8)
        return ScriptDocument(url: url, text: text, bookmark: Bookmarks.make(url))
    }

    var bookmarkData: Data? { bookmark ?? Bookmarks.make(url) }

    func save() throws {
        try Bookmarks.access(url) { try text.write(to: url, atomically: true, encoding: .utf8) }
        savedText = text
        conflictText = nil
        missing = false
    }

    func keepMine() throws { try save() }

    func takeTheirs() {
        guard let theirs = conflictText else { return }
        savedText = theirs
        text = theirs
        conflictText = nil
    }

    func revealInFinder() { NSWorkspace.shared.activateFileViewerSelecting([url]) }

    func stopWatching() { watcher = nil }

    private func startWatching() {
        watcher = FileWatcher(url: url) { [weak self] in self?.diskChanged() }
    }

    private func diskChanged() {
        guard let disk = try? Bookmarks.access(url, { try String(contentsOf: url, encoding: .utf8) }) else {
            missing = !FileManager.default.fileExists(atPath: url.path)
            return
        }
        missing = false
        guard disk != savedText else { return }   // our own save, or no real change
        if isDirty {
            if disk != text { conflictText = disk }
        } else {
            savedText = disk
            text = disk
        }
    }
}

/// Session list of open scripts with create / open / save / remove / trash (D7, D8) and restore (D20).
@MainActor @Observable
final class DocumentStore {
    private(set) var documents: [ScriptDocument] = []
    var activeID: ScriptDocument.ID? { didSet { if activeID != oldValue { onActiveChange?() } } }
    var lastError: String?

    @ObservationIgnored var onActiveChange: (() -> Void)?
    @ObservationIgnored var onTextChange: ((ScriptDocument) -> Void)?

    var active: ScriptDocument? { documents.first { $0.id == activeID } }

    static let markdownTypes: [UTType] = [UTType(filenameExtension: "md"), UTType(filenameExtension: "markdown"), .plainText].compactMap { $0 }

    // MARK: CRUD

    func presentOpenPanel() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = Self.markdownTypes
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.message = "Choose Markdown scripts to add to the session"
        guard panel.runModal() == .OK else { return }
        panel.urls.forEach(open)
    }

    func open(_ url: URL) {
        if let existing = documents.first(where: { $0.url.standardizedFileURL == url.standardizedFileURL }) {
            activeID = existing.id
            return
        }
        do {
            add(try ScriptDocument.open(url))
        } catch {
            lastError = "Couldn't open \(url.lastPathComponent): \(error.localizedDescription)"
        }
    }

    func createNew() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [UTType(filenameExtension: "md") ?? .plainText]
        panel.nameFieldStringValue = "Untitled Script.md"
        panel.message = "Create a new Markdown script"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let starter = "# \(url.deletingPathExtension().lastPathComponent)\n\nStart writing your script here.\n"
        do {
            try starter.write(to: url, atomically: true, encoding: .utf8)
            add(try ScriptDocument.open(url))
        } catch {
            lastError = "Couldn't create \(url.lastPathComponent): \(error.localizedDescription)"
        }
    }

    func save(_ doc: ScriptDocument) {
        do { try doc.save() } catch { lastError = "Couldn't save \(doc.name): \(error.localizedDescription)" }
    }

    func saveAll() { documents.filter(\.isDirty).forEach(save) }

    /// Remove from the session only; the file is untouched.
    func remove(_ doc: ScriptDocument) {
        doc.stopWatching()
        let idx = documents.firstIndex { $0.id == doc.id }
        documents.removeAll { $0.id == doc.id }
        if activeID == doc.id {
            activeID = idx.flatMap { documents.indices.contains($0) ? documents[$0].id : documents.last?.id }
        }
    }

    /// Move the file to the Trash (recoverable) after confirmation (D8).
    func confirmAndTrash(_ doc: ScriptDocument) {
        let alert = NSAlert()
        alert.messageText = "Move “\(doc.url.lastPathComponent)” to the Trash?"
        alert.informativeText = "The file will be removed from this session and moved to the Trash. You can restore it from the Trash."
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Move to Trash")
        alert.addButton(withTitle: "Cancel")
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        do {
            try Bookmarks.access(doc.url) { try FileManager.default.trashItem(at: doc.url, resultingItemURL: nil) }
            remove(doc)
        } catch {
            lastError = "Couldn't move \(doc.name) to the Trash: \(error.localizedDescription)"
        }
    }

    /// Close with a save prompt when there are unsaved edits.
    func confirmAndRemove(_ doc: ScriptDocument) {
        if doc.isDirty {
            let alert = NSAlert()
            alert.messageText = "Save changes to “\(doc.name)” before removing it from the session?"
            alert.addButton(withTitle: "Save")
            alert.addButton(withTitle: "Cancel")
            alert.addButton(withTitle: "Don't Save")
            switch alert.runModal() {
            case .alertFirstButtonReturn: save(doc)
            case .alertSecondButtonReturn: return
            default: break
            }
        }
        remove(doc)
    }

    func move(from: IndexSet, to: Int) { documents.move(fromOffsets: from, toOffset: to) }

    func select(offset: Int) {
        guard !documents.isEmpty else { return }
        let i = documents.firstIndex { $0.id == activeID } ?? 0
        activeID = documents[(i + offset + documents.count) % documents.count].id
    }

    private func add(_ doc: ScriptDocument) {
        doc.onTextChange = { [weak self] d in self?.onTextChange?(d) }
        documents.append(doc)
        activeID = doc.id
    }

    // MARK: Session restore (D20)

    private struct SessionEntry: Codable { var bookmark: Data; var position: Double }
    private struct Session: Codable { var entries: [SessionEntry]; var activeIndex: Int? }
    private static let sessionKey = "session.v1"

    func saveSession(defaults: UserDefaults = .standard) {
        let entries = documents.compactMap { d in d.bookmarkData.map { SessionEntry(bookmark: $0, position: d.position) } }
        let session = Session(entries: entries, activeIndex: documents.firstIndex { $0.id == activeID })
        if let data = try? JSONEncoder().encode(session) { defaults.set(data, forKey: Self.sessionKey) }
    }

    func restoreSession(defaults: UserDefaults = .standard) {
        guard let data = defaults.data(forKey: Self.sessionKey),
              let session = try? JSONDecoder().decode(Session.self, from: data) else { return }
        for entry in session.entries {
            guard let url = Bookmarks.resolve(entry.bookmark),
                  let doc = try? Bookmarks.access(url, { try ScriptDocument.open(url) }) else { continue }
            doc.position = entry.position
            add(doc)
        }
        if let i = session.activeIndex, documents.indices.contains(i) { activeID = documents[i].id }
    }
}

/// Bookmarks keep file access across launches; security-scoped so a future
/// sandboxed (App Store) build works unchanged (D23).
enum Bookmarks {
    static func make(_ url: URL) -> Data? {
        (try? url.bookmarkData(options: [.withSecurityScope], includingResourceValuesForKeys: nil, relativeTo: nil))
            ?? (try? url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil))
    }

    static func resolve(_ data: Data) -> URL? {
        var stale = false
        return (try? URL(resolvingBookmarkData: data, options: [.withSecurityScope], relativeTo: nil, bookmarkDataIsStale: &stale))
            ?? (try? URL(resolvingBookmarkData: data, options: [], relativeTo: nil, bookmarkDataIsStale: &stale))
    }

    static func access<T>(_ url: URL, _ body: () throws -> T) throws -> T {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        return try body()
    }
}
