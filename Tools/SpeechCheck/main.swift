// SPDX-License-Identifier: GPL-3.0-or-later
// Offline end-to-end check: synthesized speech → on-device SpeechAnalyzer → ScriptAligner.
// Run: scripts/speech-check.sh [script.md] ["text to speak"]
import AVFoundation
import Speech
let scriptText = try! String(contentsOfFile: CommandLine.arguments[1], encoding: .utf8)
let script = Script.parse(scriptText)
let aligner = ScriptAligner(script: script)
@MainActor func run() async throws {
    guard let locale = await SpeechTranscriber.supportedLocale(equivalentTo: Locale(identifier: "en-US")) else { print("no locale"); return }
    let t = SpeechTranscriber(locale: locale, transcriptionOptions: [], reportingOptions: [.volatileResults], attributeOptions: [])
    if let req = try await AssetInventory.assetInstallationRequest(supporting: [t]) { print("downloading model…"); try await req.downloadAndInstall() }
    let analyzer = SpeechAnalyzer(modules: [t])
    let file = try AVAudioFile(forReading: URL(fileURLWithPath: CommandLine.arguments[2]))
    let task = Task { () -> [String] in
        var finalized: [String] = []
        var pos = 0
        var log: [String] = []
        for try await r in t.results {
            let words = String(r.text.characters).split(whereSeparator: \.isWhitespace).map(String.init)
            if r.isFinal { finalized += words }
            let combined = r.isFinal ? finalized : finalized + words
            if let m = aligner.align(spoken: combined, near: pos) {
                pos = m.nextIndex
                log.append("\(r.isFinal ? "F" : "v") heard …\(combined.suffix(3).joined(separator: " ")) → next=\(m.nextIndex) '\(script.words[min(m.nextIndex, script.words.count-1)].text)' conf=\(String(format: "%.2f", m.confidence))")
            }
        }
        return log
    }
    try await analyzer.start(inputAudioFile: file, finishAfterFile: true)
    let log = try await task.value
    log.forEach { print($0) }
}
try await run()
