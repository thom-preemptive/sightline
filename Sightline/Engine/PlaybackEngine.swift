// SPDX-License-Identifier: GPL-3.0-or-later
import Foundation
import Observation
import QuartzCore

/// Owns the reading position and advances it in Scroll, RSVP or PRISM mode.
@MainActor @Observable
final class PlaybackEngine {
    private(set) var script: Script = .empty
    private(set) var chunks: [RSVPChunk] = []
    /// Word index (fractional while scrolling). Shared by both modes (D13).
    /// Changes every frame: only the scroll offset should read it.
    @ObservationIgnored var position: Double = 0 {
        didSet {
            let i = Int(position)
            if i != currentWord { currentWord = i }
            onPositionChange?(position)
        }
    }
    /// Per-frame position callback for the scroll layer (bypasses SwiftUI, see ScrollStrip).
    @ObservationIgnored var onPositionChange: ((Double) -> Void)?
    /// Whole-word position; changes only when a new word is reached. Views other than
    /// the scroll offset read this so they don't re-render at frame rate.
    private(set) var currentWord = 0
    private(set) var chunkIndex = 0
    @ObservationIgnored private(set) var chunkElapsed: Double = 0
    private(set) var isPlaying = false
    private(set) var pacingState: Pacer.State = .manual
    @ObservationIgnored private(set) var currentFactor: Double = 1

    // Stats for telemetry (D31).
    @ObservationIgnored private(set) var frameDrops = 0
    @ObservationIgnored private(set) var frames = 0
    @ObservationIgnored private(set) var syncLosses = 0
    @ObservationIgnored private(set) var resyncJumps = 0
    @ObservationIgnored private(set) var trackedSeconds: Double = 0
    @ObservationIgnored private(set) var playedSeconds: Double = 0

    let settings: AppSettings
    @ObservationIgnored var voice: VoiceSignal = VoiceSignal()
    var pacer = Pacer()
    /// If the speaker is this many words ahead (they skipped ahead), jump to them.
    var resyncJumpWords = 20

    private var timer: Timer?
    private var lastTick: CFTimeInterval = 0

    init(settings: AppSettings) { self.settings = settings }

    var mode: DisplayMode { settings.s.mode }
    var currentChunk: RSVPChunk? { chunks.indices.contains(chunkIndex) ? chunks[chunkIndex] : nil }
    var wordIndex: Int { min(max(0, currentWord), max(0, script.wordCount - 1)) }
    var progress: Double { script.wordCount == 0 ? 0 : Double(currentWord) / Double(script.wordCount) }

    // MARK: Script

    /// Replace the script (new doc or live edit), keeping the position (D9).
    func load(_ newScript: Script, position newPosition: Double? = nil) {
        script = newScript
        rebuildChunks()
        position = min(newPosition ?? position, Double(newScript.wordCount))
        syncChunkToPosition()
    }

    func rebuildChunks() {
        // PRISM always centers one word (D65).
        let maxWords = mode == .prism ? 1 : settings.s.rsvpMaxWords
        chunks = RSVPChunker.chunks(for: script, maxWords: maxWords, timing: settings.s.rsvpTiming)
        syncChunkToPosition()
    }

    // MARK: Transport

    func togglePlay() { isPlaying ? pause() : play() }

    func play() {
        guard script.wordCount > 0 else { return }
        if position >= Double(script.wordCount) { seek(to: 0) }
        isPlaying = true
        lastTick = CACurrentMediaTime()
        timer?.invalidate()
        let t = Timer(timeInterval: 1.0 / 120, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    func pause() {
        isPlaying = false
        timer?.invalidate()
        timer = nil
    }

    func seek(to wordIndex: Double) {
        position = min(max(0, wordIndex), Double(script.wordCount))
        syncChunkToPosition()
    }

    func setMode(_ m: DisplayMode) {
        guard m != settings.s.mode else { return }
        // Shared word index (D13): leave serial modes at the start of the chunk on screen.
        let anchor = mode.isSerial ? (currentChunk?.wordRange.lowerBound ?? Int(position)) : Int(position)
        settings.s.mode = m
        position = Double(anchor)
        if m.isSerial { rebuildChunks() }
    }

    /// Pedal / hotkey step: next or previous block (Scroll) or chunk (RSVP, PRISM).
    func step(_ direction: Int) {
        if mode.isSerial {
            var i = chunkIndex + direction
            while chunks.indices.contains(i), chunks[i].isBeat { i += direction }
            guard chunks.indices.contains(i) else { return }
            chunkIndex = i; chunkElapsed = 0
            position = Double(chunks[i].wordRange.lowerBound)
            return
        }
        let wordBlocks = script.blocks.compactMap(\.wordRange)
        guard !wordBlocks.isEmpty else { return }
        let current = wordBlocks.lastIndex { Double($0.lowerBound) <= position + 0.001 } ?? 0
        let target: Int
        if direction > 0 { target = min(wordBlocks.count - 1, current + 1) }
        else {
            // Back goes to the start of this block first, like a music player.
            let atStart = position - Double(wordBlocks[current].lowerBound) < 1
            target = atStart ? max(0, current - 1) : current
        }
        seek(to: Double(wordBlocks[target].lowerBound))
    }

    private func syncChunkToPosition() {
        guard !chunks.isEmpty else { chunkIndex = 0; return }
        chunkIndex = RSVPChunker.chunkIndex(containing: Int(position), in: chunks)
        chunkElapsed = 0
    }

    // MARK: Tick

    private func tick() {
        let now = CACurrentMediaTime()
        let dt = min(0.1, now - lastTick)
        lastTick = now
        frames += 1
        if dt > 1.5 / 60 { frameDrops += 1 }
        playedSeconds += dt

        let input = Pacer.Input(
            voiceMode: settings.s.voiceMode,
            displayMode: mode,
            position: position,
            spokenIndex: voice.spokenIndex,
            sinceAlignment: voice.lastAlignment.map { now - $0 } ?? .infinity,
            sinceSpeech: voice.lastSpeech.map { now - $0 } ?? .infinity,
            chunkWords: currentChunk?.wordRange.count ?? 1
        )
        let (f, state) = pacer.factor(input)
        if pacingState == .tracking, state == .gate { syncLosses += 1 }
        if state == .tracking { trackedSeconds += dt }
        if pacingState != state { pacingState = state }
        currentFactor = f

        // Speaker jumped ahead (skipped a section): follow them.
        if state == .tracking, let spoken = voice.spokenIndex, Double(spoken) - position > Double(resyncJumpWords) {
            resyncJumps += 1
            seek(to: Double(spoken))
            return
        }

        let wps = settings.s.wpm / 60 * f
        switch mode {
        case .scroll:
            position += wps * dt
        case .rsvp, .prism:
            guard let c = currentChunk else { break }
            chunkElapsed += dt * f
            if chunkElapsed >= c.seconds(wpm: settings.s.wpm) {
                if chunkIndex + 1 < chunks.count {
                    chunkIndex += 1
                    chunkElapsed = 0
                    position = Double(chunks[chunkIndex].wordRange.lowerBound)
                } else {
                    position = Double(script.wordCount)
                }
            }
        }
        if position >= Double(script.wordCount) {
            position = Double(script.wordCount)
            pause()
        }
    }

    func resetStats() {
        frameDrops = 0; frames = 0; syncLosses = 0; resyncJumps = 0; trackedSeconds = 0; playedSeconds = 0
    }
}

/// Latest voice information the engine reads each tick (written by VoiceEngine).
struct VoiceSignal: Sendable {
    var spokenIndex: Int?
    var lastAlignment: CFTimeInterval?
    var lastSpeech: CFTimeInterval?
}
