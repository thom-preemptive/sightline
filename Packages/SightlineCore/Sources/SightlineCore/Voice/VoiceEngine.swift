// SPDX-License-Identifier: GPL-3.0-or-later
@preconcurrency import AVFoundation
import Observation
import QuartzCore
import Speech

/// Microphone → voice activity + on-device speech recognition → script position (D5).
/// Audio is processed in memory on this Mac only; nothing is recorded or uploaded.
@MainActor @Observable
public final class VoiceEngine {
    public enum Status: Equatable {
        case off
        case starting(String)
        case listening
        case failed(String)
    }

    public private(set) var status: Status = .off
    /// Smoothed input level 0…1 for the meter.
    public private(set) var level: Double = 0
    public private(set) var isSpeaking = false
    /// Last few recognized words (for display/debug only; never persisted or sent).
    public private(set) var recentWords: [String] = []
    public private(set) var signal = VoiceSignal()
    public private(set) var recognitionEnabled = false

    /// Called on the main actor whenever `signal` changes.
    public init() {}

    @ObservationIgnored public var onSignal: ((VoiceSignal) -> Void)?
    /// Current display position, used to bias alignment toward where the reader is.
    @ObservationIgnored public var positionProvider: () -> Int = { 0 }
    @ObservationIgnored public var aligner = ScriptAligner(words: [])

    @ObservationIgnored private var audioEngine: AVAudioEngine?
    @ObservationIgnored private var pipe: AudioPipe?
    @ObservationIgnored private var analyzer: SpeechAnalyzer?
    @ObservationIgnored private var resultsTask: Task<Void, Never>?
    @ObservationIgnored private var finalized: [String] = []
    @ObservationIgnored private var noiseFloor: Double = 0.01
    @ObservationIgnored private var audioStart: CFTimeInterval?
    /// Recognition latency samples (seconds from speech to result), for telemetry (D31).
    @ObservationIgnored public private(set) var latencySamples: [Double] = []

    /// Mean latency since the last call, then reset.
    public func drainMeanLatency() -> Double? {
        defer { latencySamples = [] }
        return latencySamples.isEmpty ? nil : latencySamples.reduce(0, +) / Double(latencySamples.count)
    }

    public var isRunning: Bool { audioEngine != nil }

    public func updateScript(_ script: Script) { aligner = ScriptAligner(script: script) }

    /// Start listening. `recognize` = speech-follow; false = voice-activity only.
    public func start(recognize: Bool, localeID: String?) async {
        stop()
        status = .starting("Requesting microphone access…")
        guard await AVAudioApplication.requestRecordPermission() else {
            status = .failed(Self.micDeniedMessage)
            return
        }
        #if os(iOS)
        do {
            // Measurement mode keeps the system's voice processing off the level and recognition input;
            // mixWithOthers lets a video app record at the same time.
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .measurement, options: [.mixWithOthers, .allowBluetoothHFP, .defaultToSpeaker])
            try session.setActive(true)
        } catch {
            status = .failed("Couldn't start the audio session (\(error.localizedDescription)).")
            return
        }
        #endif

        var transcriber: SpeechTranscriber?
        var analyzerFormat: AVAudioFormat?
        if recognize {
            do {
                status = .starting("Preparing on-device speech model…")
                let wanted = localeID.map(Locale.init(identifier:)) ?? .current
                guard let locale = await SpeechTranscriber.supportedLocale(equivalentTo: wanted) else {
                    status = .failed("On-device speech recognition doesn't support \(wanted.identifier). Using voice activity instead.")
                    return await start(recognize: false, localeID: nil)
                }
                let t = SpeechTranscriber(locale: locale, transcriptionOptions: [], reportingOptions: [.volatileResults], attributeOptions: [])
                if let request = try await AssetInventory.assetInstallationRequest(supporting: [t]) {
                    status = .starting("Downloading speech model for \(locale.identifier)…")
                    try await request.downloadAndInstall()
                }
                transcriber = t
                analyzerFormat = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [t])
            } catch {
                status = .failed("Speech recognition unavailable (\(error.localizedDescription)). Using voice activity instead.")
                transcriber = nil
            }
        }

        let engine = AVAudioEngine()
        let input = engine.inputNode
        let inputFormat = input.outputFormat(forBus: 0)
        guard inputFormat.sampleRate > 0 else {
            status = .failed("No microphone input available.")
            return
        }

        let (stream, continuation) = AsyncStream<AnalyzerInput>.makeStream()
        let pipe = AudioPipe(inputFormat: inputFormat, outputFormat: analyzerFormat, continuation: transcriber == nil ? nil : continuation)
        pipe.onLevel = { [weak self] rms in
            Task { @MainActor in self?.handleLevel(rms) }
        }
        input.installTap(onBus: 0, bufferSize: 2048, format: inputFormat, block: Self.tapBlock(pipe))

        if let transcriber {
            let analyzer = SpeechAnalyzer(modules: [transcriber])
            self.analyzer = analyzer
            finalized = []
            resultsTask = Task { [weak self] in
                do {
                    for try await result in transcriber.results {
                        let text = String(result.text.characters)
                        self?.recordLatency(audioEnd: result.range.end.seconds)
                        self?.handleTranscript(text, isFinal: result.isFinal)
                    }
                } catch {
                    self?.status = .failed("Speech recognition stopped: \(error.localizedDescription)")
                }
            }
            do {
                try await analyzer.start(inputSequence: stream)
            } catch {
                status = .failed("Couldn't start speech recognition: \(error.localizedDescription)")
            }
        } else {
            continuation.finish()
        }

        do {
            engine.prepare()
            try engine.start()
        } catch {
            input.removeTap(onBus: 0)
            status = .failed("Couldn't start the microphone: \(error.localizedDescription)")
            return
        }
        audioEngine = engine
        audioStart = CACurrentMediaTime()
        self.pipe = pipe
        recognitionEnabled = transcriber != nil
        if case .failed = status {} else { status = .listening }
    }

    #if os(iOS)
    static let micDeniedMessage = "Microphone access denied. Enable it in Settings › Sightline."
    #else
    static let micDeniedMessage = "Microphone access denied. Enable Sightline in System Settings › Privacy & Security › Microphone."
    #endif

    public func stop() {
        #if os(iOS)
        if audioEngine != nil { try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation) }
        #endif
        audioEngine?.inputNode.removeTap(onBus: 0)
        audioEngine?.stop()
        audioEngine = nil
        pipe?.finish()
        pipe = nil
        resultsTask?.cancel()
        resultsTask = nil
        if let analyzer {
            Task { await analyzer.cancelAndFinishNow() }
        }
        analyzer = nil
        recognitionEnabled = false
        status = .off
        level = 0
        isSpeaking = false
        signal = VoiceSignal()
        recentWords = []
        onSignal?(signal)
    }

    /// Forget alignment (e.g. after a manual seek or document switch).
    public func resetAlignment() {
        finalized = []
        signal.spokenIndex = nil
        signal.lastAlignment = nil
        onSignal?(signal)
    }

    // MARK: Handlers

    private func recordLatency(audioEnd: Double) {
        guard let start = audioStart, audioEnd.isFinite, audioEnd > 0 else { return }
        let latency = CACurrentMediaTime() - start - audioEnd
        if latency >= 0, latency < 10 { latencySamples.append(latency) }
        if latencySamples.count > 2000 { latencySamples.removeFirst(1000) }
    }

    /// The tap runs on AVFAudio's realtime queue. A closure written inside this @MainActor class
    /// inherits main-actor isolation, and Swift 6 traps when it runs off the main thread, so build
    /// it in a nonisolated context.
    private nonisolated static func tapBlock(_ pipe: AudioPipe) -> AVAudioNodeTapBlock {
        { buffer, _ in pipe.process(buffer) }
    }

    private func handleLevel(_ rms: Double) {
        // Adaptive noise floor: drifts down quickly, up slowly.
        noiseFloor = rms < noiseFloor ? noiseFloor * 0.9 + rms * 0.1 : noiseFloor * 0.999 + rms * 0.001
        let threshold = max(0.008, noiseFloor * 2.5)
        let speaking = rms > threshold
        level = level * 0.7 + min(1, rms * 12) * 0.3
        isSpeaking = speaking
        if speaking {
            signal.lastSpeech = CACurrentMediaTime()
            onSignal?(signal)
        }
    }

    private func handleTranscript(_ text: String, isFinal: Bool) {
        let words = text.split(whereSeparator: \.isWhitespace).map(String.init)
        if isFinal { finalized = Array((finalized + words).suffix(24)) }
        let combined = isFinal ? finalized : Array((finalized + words).suffix(24))
        recentWords = Array(combined.suffix(8))
        let near = signal.spokenIndex ?? positionProvider()
        if let match = aligner.align(spoken: combined, near: near) {
            signal.spokenIndex = match.nextIndex
            signal.lastAlignment = CACurrentMediaTime()
        }
        signal.lastSpeech = CACurrentMediaTime()
        onSignal?(signal)
    }
}

/// Runs on the audio thread: level metering and format conversion for the analyzer.
private final class AudioPipe: @unchecked Sendable {
    var onLevel: (@Sendable (Double) -> Void)?
    private let converter: AVAudioConverter?
    private let outputFormat: AVAudioFormat?
    private let continuation: AsyncStream<AnalyzerInput>.Continuation?

    init(inputFormat: AVAudioFormat, outputFormat: AVAudioFormat?, continuation: AsyncStream<AnalyzerInput>.Continuation?) {
        self.outputFormat = outputFormat
        self.continuation = continuation
        if let outputFormat, outputFormat != inputFormat {
            converter = AVAudioConverter(from: inputFormat, to: outputFormat)
        } else {
            converter = nil
        }
    }

    func process(_ buffer: AVAudioPCMBuffer) {
        onLevel?(Self.rms(buffer))
        guard let continuation else { return }
        guard let converter, let outputFormat else {
            continuation.yield(AnalyzerInput(buffer: buffer))
            return
        }
        let ratio = outputFormat.sampleRate / buffer.format.sampleRate
        let capacity = AVAudioFrameCount(Double(buffer.frameLength) * ratio) + 32
        guard let out = AVAudioPCMBuffer(pcmFormat: outputFormat, frameCapacity: capacity) else { return }
        var consumed = false
        var error: NSError?
        converter.convert(to: out, error: &error) { _, status in
            if consumed { status.pointee = .noDataNow; return nil }
            consumed = true
            status.pointee = .haveData
            return buffer
        }
        if error == nil, out.frameLength > 0 { continuation.yield(AnalyzerInput(buffer: out)) }
    }

    func finish() { continuation?.finish() }

    static func rms(_ buffer: AVAudioPCMBuffer) -> Double {
        guard let data = buffer.floatChannelData, buffer.frameLength > 0 else { return 0 }
        let n = Int(buffer.frameLength)
        var sum: Float = 0
        let ch = data[0]
        for i in 0..<n { sum += ch[i] * ch[i] }
        return Double(sqrt(sum / Float(n)))
    }
}
