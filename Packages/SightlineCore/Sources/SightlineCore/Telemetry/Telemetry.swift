// SPDX-License-Identifier: GPL-3.0-or-later
import Foundation
import Observation
#if canImport(MetricKit)
import MetricKit
#endif
#if !SIGHTLINE_NO_TELEMETRY
import Aptabase
#endif

/// A telemetry property value. Deliberately limited to scalars so no free text
/// (script words, file names) can slip in by accident (D31).
public enum TelemetryValue: Codable, Hashable, Sendable, CustomStringConvertible {
    case int(Int), double(Double), bool(Bool), label(String)

    public var description: String {
        switch self {
        case .int(let v): "\(v)"
        case .double(let v): String(format: "%.3f", v)
        case .bool(let v): "\(v)"
        case .label(let v): v
        }
    }
}

/// Swappable backend: forks can point this at their own server or compile it out (D32).
public protocol TelemetryBackend: Sendable {
    func send(_ name: String, _ props: [String: TelemetryValue])
}

public struct NoopTelemetryBackend: TelemetryBackend {
    public func send(_ name: String, _ props: [String: TelemetryValue]) {}
}

#if !SIGHTLINE_NO_TELEMETRY
/// Aptabase (MIT SDK, AGPL self-hostable server).
public struct AptabaseBackend: TelemetryBackend {
    public init(appKey: String, host: String?) {
        if let host, !host.isEmpty {
            Aptabase.shared.initialize(appKey: appKey, with: InitOptions(host: host))
        } else {
            Aptabase.shared.initialize(appKey: appKey)
        }
    }

    public func send(_ name: String, _ props: [String: TelemetryValue]) {
        var p: [String: Value] = [:]
        for (k, v) in props {
            switch v {
            case .int(let i): p[k] = i
            case .double(let d): p[k] = d
            case .bool(let b): p[k] = b ? "true" : "false"
            case .label(let s): p[k] = s
            }
        }
        Aptabase.shared.trackEvent(name, with: p)
    }
}
#endif

/// Opt-in telemetry with an inspectable log (D30). Nothing is sent before consent.
@MainActor @Observable
public final class TelemetryCenter {
    public enum Consent: String, Codable { case undecided, granted, denied }

    public struct SentEvent: Codable, Identifiable, Hashable {
        public var id = UUID()
        public var date: Date
        public var name: String
        public var props: [String: TelemetryValue]
    }

    public private(set) var consent: Consent { didSet { defaults.set(consent.rawValue, forKey: Keys.consent) } }
    public private(set) var log: [SentEvent] = []
    public private(set) var installID: String

    /// True when this build has a backend configured (an Aptabase app key in Info.plist).
    public let isAvailable: Bool

    @ObservationIgnored private var backend: TelemetryBackend = NoopTelemetryBackend()
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var metrics: MetricsSubscriber?
    private enum Keys {
        static let consent = "telemetry.consent"
        static let install = "telemetry.installID"
        static let log = "telemetry.log"
    }
    private static let logLimit = 500

    public init(defaults: UserDefaults = .standard, bundle: Bundle = .main) {
        self.defaults = defaults
        consent = Consent(rawValue: defaults.string(forKey: Keys.consent) ?? "") ?? .undecided
        installID = defaults.string(forKey: Keys.install) ?? UUID().uuidString
        if let data = defaults.data(forKey: Keys.log), let saved = try? JSONDecoder().decode([SentEvent].self, from: data) {
            log = saved
        }
        #if SIGHTLINE_NO_TELEMETRY
        isAvailable = false
        #else
        let key = (bundle.object(forInfoDictionaryKey: "SightlineAptabaseAppKey") as? String)?.trimmingCharacters(in: .whitespaces) ?? ""
        isAvailable = !key.isEmpty
        #endif
        defaults.set(installID, forKey: Keys.install)
        if consent == .granted { activate(bundle: bundle) }
    }

    public func setConsent(_ granted: Bool) {
        consent = granted ? .granted : .denied
        if granted { activate(bundle: .main) } else { deactivate() }
    }

    public func resetInstallID() {
        installID = UUID().uuidString
        defaults.set(installID, forKey: Keys.install)
    }

    public func clearLog() {
        log = []
        defaults.removeObject(forKey: Keys.log)
    }

    /// Record an event. Dropped unless the user opted in.
    public func track(_ name: String, _ props: [String: TelemetryValue] = [:]) {
        guard consent == .granted, isAvailable else { return }
        var p = props
        p["install"] = .label(installID)
        backend.send(name, p)
        log.insert(SentEvent(date: Date(), name: name, props: p), at: 0)
        if log.count > Self.logLimit { log.removeLast(log.count - Self.logLimit) }
        if let data = try? JSONEncoder().encode(log) { defaults.set(data, forKey: Keys.log) }
    }

    private func activate(bundle: Bundle) {
        #if !SIGHTLINE_NO_TELEMETRY
        guard isAvailable, backend is NoopTelemetryBackend,
              let key = bundle.object(forInfoDictionaryKey: "SightlineAptabaseAppKey") as? String else { return }
        let host = bundle.object(forInfoDictionaryKey: "SightlineAptabaseHost") as? String
        backend = AptabaseBackend(appKey: key, host: host)
        #endif
        #if canImport(MetricKit)
        if metrics == nil {
            let sub = MetricsSubscriber { [weak self] name, props in
                Task { @MainActor in self?.track(name, props) }
            }
            MXMetricManager.shared.add(sub)
            metrics = sub
        }
        #endif
    }

    private func deactivate() {
        backend = NoopTelemetryBackend()
        #if canImport(MetricKit)
        if let metrics { MXMetricManager.shared.remove(metrics) }
        metrics = nil
        #endif
    }
}

#if canImport(MetricKit)
/// Forwards crash/hang counts from Apple's on-device MetricKit diagnostics. Only counts and
/// exception types are sent, never call stacks or anything that could carry user content.
public final class MetricsSubscriber: NSObject, MXMetricManagerSubscriber, @unchecked Sendable {
    private let emit: @Sendable (String, [String: TelemetryValue]) -> Void

    public init(emit: @escaping @Sendable (String, [String: TelemetryValue]) -> Void) { self.emit = emit }

    public func didReceive(_ payloads: [MXDiagnosticPayload]) {
        for p in payloads {
            let crashes = p.crashDiagnostics ?? []
            let hangs = p.hangDiagnostics ?? []
            guard !crashes.isEmpty || !hangs.isEmpty else { continue }
            var props: [String: TelemetryValue] = ["crashes": .int(crashes.count), "hangs": .int(hangs.count)]
            if let type = crashes.first?.exceptionType { props["exceptionType"] = .int(type.intValue) }
            if let signal = crashes.first?.signal { props["signal"] = .int(signal.intValue) }
            emit("diagnostics", props)
        }
    }
}
#endif
