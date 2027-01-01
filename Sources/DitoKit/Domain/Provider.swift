/// A company or server that turns speech into words online, with your own key.
public enum Provider: String, CaseIterable, Identifiable, Sendable {
    case groq, openAI = "openai", deepgram, elevenLabs = "elevenlabs"
    /// Any server that speaks the same language as OpenAI's.
    case custom

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .groq: "Groq"
        case .openAI: "OpenAI"
        case .deepgram: "Deepgram"
        case .elevenLabs: "ElevenLabs"
        case .custom: "Your server"
        }
    }

    /// The name in the middle of a sentence.
    public var name: String { self == .custom ? "your server" : title }

    /// The models to choose from, the best first. A custom server's model is part of its address.
    public var models: [OnlineModel] {
        switch self {
        case .groq:
            [
                OnlineModel(provider: self, name: "whisper-large-v3-turbo", title: "Whisper Large v3 Turbo", summary: "Fastest"),
                OnlineModel(provider: self, name: "whisper-large-v3", title: "Whisper Large v3", summary: "More accurate"),
            ]
        case .openAI: [OnlineModel(provider: self, name: "gpt-transcribe", title: "GPT Transcribe", summary: "Most accurate")]
        case .deepgram: [OnlineModel(provider: self, name: "nova-3", title: "Nova-3", summary: "Fast, many languages")]
        case .elevenLabs: [OnlineModel(provider: self, name: "scribe_v3", title: "Scribe v3", summary: "Most accurate")]
        case .custom: []
        }
    }

    /// Where to get a key.
    public var keyPage: String? {
        switch self {
        case .groq: "https://console.groq.com/keys"
        case .openAI: "https://platform.openai.com/api-keys"
        case .deepgram: "https://console.deepgram.com"
        case .elevenLabs: "https://elevenlabs.io/app/settings/api-keys"
        case .custom: nil
        }
    }

    /// Whose key it looks like, from how it starts. Nil if that doesn't say enough.
    public static func owner(of key: String) -> Provider? {
        if key.hasPrefix("gsk_") { return .groq }
        if key.hasPrefix("sk_") { return .elevenLabs }
        // Other companies' keys start with "sk-" too.
        if key.hasPrefix("sk-"), !key.hasPrefix("sk-ant-"), !key.hasPrefix("sk-or-") { return .openAI }
        if key.count == 40, key.allSatisfy(\.isHexDigit) { return .deepgram }
        return nil
    }
}

/// A model that runs at a provider. `name` is what the provider calls it.
public struct OnlineModel: Hashable, Identifiable, Sendable {
    public let provider: Provider
    public let name: String
    public let title: String
    public let summary: String

    public var id: String { "\(provider.rawValue)/\(name)" }

    public static func == (one: OnlineModel, other: OnlineModel) -> Bool { one.id == other.id }
    public func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

/// What does the work: a model on this device, or one online.
public enum SpeechChoice: Hashable, Identifiable, Sendable {
    case local(SpeechModel)
    case online(OnlineModel)

    /// How it's saved in the settings. Only online models have a slash.
    public var id: String {
        switch self {
        case .local(let model): model.rawValue
        case .online(let model): model.id
        }
    }

    public var title: String {
        switch self {
        case .local(let model): model.title
        case .online(let model): model.title
        }
    }

    public var local: SpeechModel? { if case .local(let model) = self { model } else { nil } }
    /// Who hears your voice. Nil if it stays on this device.
    public var provider: Provider? { if case .online(let model) = self { model.provider } else { nil } }
    public var isOnline: Bool { provider != nil }

    /// The online models understand all of Dito's languages.
    public func understands(_ language: SpokenLanguage) -> Bool { local?.understands(language) ?? true }

    public init?(id: String) {
        let parts = id.split(separator: "/", maxSplits: 1).map(String.init)
        if parts.count == 2, let provider = Provider(rawValue: parts[0]) {
            if provider == .custom {
                self = .online(.custom(named: parts[1]))
            } else if let model = provider.models.first(where: { $0.name == parts[1] }) {
                self = .online(model)
            } else {
                return nil
            }
        } else if let model = SpeechModel(rawValue: id) {
            self = .local(model)
        } else {
            return nil
        }
    }
}

extension OnlineModel {
    static func custom(named name: String) -> OnlineModel {
        OnlineModel(provider: .custom, name: name, title: name, summary: "OpenAI-compatible")
    }
}
