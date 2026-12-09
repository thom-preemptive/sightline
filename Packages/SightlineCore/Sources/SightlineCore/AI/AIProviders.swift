// SPDX-License-Identifier: GPL-3.0-or-later
import Foundation
import FoundationModels
import Security

/// Which model the script assist talks to (D67).
public enum AIProviderKind: String, Codable, CaseIterable, Identifiable, Sendable {
    case apple, anthropic, openAI
    public var id: String { rawValue }
    public var label: String {
        switch self {
        case .apple: "Apple Intelligence (on this Mac)"
        case .anthropic: "Anthropic (Claude)"
        case .openAI: "OpenAI-compatible endpoint"
        }
    }
    public var shortLabel: String {
        switch self {
        case .apple: "Apple Intelligence"
        case .anthropic: "Claude"
        case .openAI: "OpenAI-compatible"
        }
    }
}

/// AI preferences, stored inside `AppSettings` (no secrets: keys live in the Keychain).
public struct AISettings: Codable, Hashable, Sendable {
    public static let defaultAnthropicModel = "claude-opus-5-5"
    public static let defaultOpenAIBaseURL = "https://api.openai.com/v1"

    public var provider: AIProviderKind = .apple
    public var anthropicModel = Self.defaultAnthropicModel
    public var openAIBaseURL = Self.defaultOpenAIBaseURL
    public var openAIModel = ""
    /// Cloud destinations the user has seen the one-time notice for (D68).
    public var acknowledgedCloud: Set<String> = []
    public var library = TemplateLibrary()

    public init() {}
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = AISettings()
        provider = (try? c.decode(AIProviderKind.self, forKey: .provider)) ?? d.provider
        anthropicModel = (try? c.decode(String.self, forKey: .anthropicModel)) ?? d.anthropicModel
        openAIBaseURL = (try? c.decode(String.self, forKey: .openAIBaseURL)) ?? d.openAIBaseURL
        openAIModel = (try? c.decode(String.self, forKey: .openAIModel)) ?? d.openAIModel
        acknowledgedCloud = (try? c.decode(Set<String>.self, forKey: .acknowledgedCloud)) ?? d.acknowledgedCloud
        library = (try? c.decode(TemplateLibrary.self, forKey: .library)) ?? d.library
    }

    /// Identifies where script text would go, or nil when it stays on this Mac.
    public var cloudDestination: String? {
        switch provider {
        case .apple: return nil
        case .anthropic: return "api.anthropic.com"
        case .openAI:
            guard let host = URL(string: openAIBaseURL)?.host()?.lowercased() else { return "unknown" }
            return Self.isLocal(host) ? nil : host
        }
    }

    public static func isLocal(_ host: String) -> Bool {
        host == "localhost" || host == "127.0.0.1" || host == "::1" || host == "[::1]" || host.hasSuffix(".local")
    }
}

public enum AIError: LocalizedError {
    case notConfigured(String)
    case http(Int, String)
    case refused
    case truncated
    case empty
    case unavailable(String)

    public var errorDescription: String? {
        switch self {
        case .notConfigured(let m): m
        case .http(let code, let m): "The AI service returned an error (\(code)): \(m)"
        case .refused: "The model declined this request."
        case .truncated: "The response was cut off before it finished. Try a shorter selection."
        case .empty: "The model returned no text."
        case .unavailable(let m): m
        }
    }
}

/// One rewrite call. `progress` reports words received so far, where the provider streams.
public protocol AIClient: Sendable {
    /// Largest excerpt one request should carry; nil = whole script at once.
    var maxWordsPerRequest: Int? { get }
    func complete(system: String, user: String, progress: @escaping @Sendable (Int) -> Void) async throws -> String
}

// MARK: Apple Intelligence

public struct AppleIntelligenceClient: AIClient {
    /// The on-device model has a small context window shared by instructions, input and output.
    public var maxWordsPerRequest: Int? { 450 }

    public static var availabilityMessage: String? {
        switch SystemLanguageModel.default.availability {
        case .available: return nil
        #if os(iOS)
        case .unavailable(.deviceNotEligible): return "This device doesn't support Apple Intelligence."
        case .unavailable(.appleIntelligenceNotEnabled): return "Turn on Apple Intelligence in Settings to use it here."
        #else
        case .unavailable(.deviceNotEligible): return "This Mac doesn't support Apple Intelligence."
        case .unavailable(.appleIntelligenceNotEnabled): return "Turn on Apple Intelligence in System Settings to use it here."
        #endif
        case .unavailable(.modelNotReady): return "Apple Intelligence is still downloading. Try again later."
        case .unavailable: return "Apple Intelligence isn't available right now."
        }
    }

    public func complete(system: String, user: String, progress: @escaping @Sendable (Int) -> Void) async throws -> String {
        if let msg = Self.availabilityMessage { throw AIError.unavailable(msg) }
        let session = LanguageModelSession(instructions: system)
        let response = try await session.respond(to: user)
        return response.content
    }
}

// MARK: Anthropic Messages API

public struct AnthropicClient: AIClient {
    public let apiKey: String
    public let model: String
    public var maxWordsPerRequest: Int? { nil }

    /// Models that accept server-side refusal fallbacks; others would reject the field.
    private static let fallbackModels: Set<String> = [
        "claude-opus-5-5", "claude-opus-5", "claude-sonnet-5-5", "claude-fable-5-1", "claude-fable-5-2",
    ]

    public func complete(system: String, user: String, progress: @escaping @Sendable (Int) -> Void) async throws -> String {
        var req = URLRequest(url: URL(string: "https://api.anthropic.com/v1/messages")!)
        req.httpMethod = "POST"
        req.timeoutInterval = 600
        req.setValue("application/json", forHTTPHeaderField: "content-type")
        req.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        req.setValue("2026-10-21", forHTTPHeaderField: "anthropic-version")
        var body: [String: Any] = [
            "model": model,
            // Streaming, so a long script can't hit a request timeout; ~5k words needs ~8k tokens.
            "max_tokens": 64000,
            "stream": true,
            "system": system,
            "messages": [["role": "user", "content": user]],
        ]
        if Self.fallbackModels.contains(model) {
            req.setValue("server-side-fallback-2026-07-01", forHTTPHeaderField: "anthropic-beta")
            body["fallbacks"] = "default"
        }
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (bytes, response) = try await URLSession.shared.bytes(for: req)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        if status != 200 {
            var data = Data()
            for try await b in bytes { data.append(b) }
            throw AIError.http(status, Self.errorMessage(data) ?? HTTPURLResponse.localizedString(forStatusCode: status))
        }

        var text = ""
        var stopReason: String?
        for try await line in bytes.lines {
            guard line.hasPrefix("data:") else { continue }
            let json = line.dropFirst(5).trimmingCharacters(in: .whitespaces)
            guard let obj = try? JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any] else { continue }
            switch obj["type"] as? String {
            case "content_block_delta":
                if let delta = obj["delta"] as? [String: Any], delta["type"] as? String == "text_delta",
                   let t = delta["text"] as? String {
                    text += t
                    progress(text.split(whereSeparator: \.isWhitespace).count)
                }
            case "message_delta":
                if let delta = obj["delta"] as? [String: Any], let r = delta["stop_reason"] as? String { stopReason = r }
            case "error":
                let msg = (obj["error"] as? [String: Any])?["message"] as? String ?? "Stream error"
                throw AIError.http(status, msg)
            default:
                break
            }
        }
        switch stopReason {
        case "refusal": throw AIError.refused
        case "max_tokens": throw AIError.truncated
        default: break
        }
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw AIError.empty }
        return text
    }

    public static func errorMessage(_ data: Data) -> String? {
        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        return (obj["error"] as? [String: Any])?["message"] as? String
    }
}

// MARK: OpenAI-compatible chat completions (OpenAI, OpenRouter, Ollama, LM Studio)

public struct OpenAICompatibleClient: AIClient {
    public let baseURL: URL
    public let model: String
    public let apiKey: String?
    public var maxWordsPerRequest: Int? { nil }

    public func complete(system: String, user: String, progress: @escaping @Sendable (Int) -> Void) async throws -> String {
        var req = URLRequest(url: baseURL.appending(path: "chat/completions"))
        req.httpMethod = "POST"
        req.timeoutInterval = 600
        req.setValue("application/json", forHTTPHeaderField: "content-type")
        if let apiKey, !apiKey.isEmpty { req.setValue("Bearer \(apiKey)", forHTTPHeaderField: "authorization") }
        req.httpBody = try JSONSerialization.data(withJSONObject: [
            "model": model,
            "messages": [["role": "system", "content": system], ["role": "user", "content": user]],
        ] as [String: Any])

        let (data, response) = try await URLSession.shared.data(for: req)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard status == 200 else {
            throw AIError.http(status, AnthropicClient.errorMessage(data) ?? HTTPURLResponse.localizedString(forStatusCode: status))
        }
        guard let obj = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choice = (obj["choices"] as? [[String: Any]])?.first else { throw AIError.empty }
        if choice["finish_reason"] as? String == "length" { throw AIError.truncated }
        guard let text = (choice["message"] as? [String: Any])?["content"] as? String,
              !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw AIError.empty }
        return text
    }
}

// MARK: Keychain

/// API keys for cloud providers. Stored only in the login Keychain (D67).
public enum AIKeychain {
    private static let service = "tech.preemptive.sightline.ai"

    public static func key(for provider: AIProviderKind) -> String? {
        let q: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: provider.rawValue,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var out: AnyObject?
        guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess, let data = out as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    public static func setKey(_ value: String, for provider: AIProviderKind) throws {
        removeKey(for: provider)
        let q: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: provider.rawValue,
            kSecAttrLabel as String: "Sightline \(provider.shortLabel) API key",
            kSecValueData as String: Data(value.utf8),
        ]
        let status = SecItemAdd(q as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw AIError.notConfigured("Couldn't save the key to the Keychain (\(status)).")
        }
    }

    public static func removeKey(for provider: AIProviderKind) {
        SecItemDelete([
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: provider.rawValue,
        ] as CFDictionary)
    }
}

extension AISettings {
    /// A client for the configured provider, or an error that says what to set up.
    public func makeClient() throws -> any AIClient {
        switch provider {
        case .apple:
            return AppleIntelligenceClient()
        case .anthropic:
            guard let key = AIKeychain.key(for: .anthropic), !key.isEmpty else {
                throw AIError.notConfigured("Add your Anthropic API key in Settings → AI.")
            }
            let model = anthropicModel.trimmingCharacters(in: .whitespaces)
            return AnthropicClient(apiKey: key, model: model.isEmpty ? Self.defaultAnthropicModel : model)
        case .openAI:
            guard let url = URL(string: openAIBaseURL.trimmingCharacters(in: .whitespaces)), url.scheme != nil, url.host() != nil else {
                throw AIError.notConfigured("Enter a valid endpoint URL in Settings → AI.")
            }
            let model = openAIModel.trimmingCharacters(in: .whitespaces)
            guard !model.isEmpty else { throw AIError.notConfigured("Enter a model name in Settings → AI.") }
            return OpenAICompatibleClient(baseURL: url, model: model, apiKey: AIKeychain.key(for: .openAI))
        }
    }
}
