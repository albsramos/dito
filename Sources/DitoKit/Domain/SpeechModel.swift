public enum SpokenLanguage: String, CaseIterable, Identifiable, Sendable {
    case english, portuguese, spanish, french, german, italian, dutch, polish, greek
    case arabic, chinese, japanese, korean, vietnamese

    public var id: String { rawValue }
    public var title: String { rawValue.capitalized }

    /// The Parakeet models know these.
    var isEuropean: Bool {
        switch self {
        case .arabic, .chinese, .japanese, .korean, .vietnamese: false
        default: true
        }
    }
}

/// The speech models you can pick. All of them run on this Mac except Whisper, which runs at Groq.
public enum SpeechModel: String, CaseIterable, Identifiable, Sendable {
    case parakeetV2 = "v2"
    case parakeetUltra = "ultra"
    case parakeetRedux = "redux"
    case parakeetUnified = "unified"
    case phonon2 = "phonon-2"
    case cohereNano = "cohere-nano"
    case groqTurbo = "groq-whisper-turbo"
    case groqWhisper = "groq-whisper"

    public var id: String { rawValue }
    public var title: String { facts.title }
    public var summary: String { facts.summary }
    public var downloadSize: String { isOnline ? "Online" : "About \(facts.megabytes) MB" }

    /// Sends your voice to a company's computers, and needs a key from it.
    public var isOnline: Bool { Self.online.contains(self) }
    /// They share one key.
    static let online: [SpeechModel] = [.groqTurbo, .groqWhisper]
    /// The ones that are files on this Mac.
    static var local: [SpeechModel] { allCases.filter { !$0.isOnline } }

    public var coverage: String {
        switch facts.reach {
        case .english: "English only"
        case .european: "25 European languages"
        case .worldwide: "14 languages"
        case .any: "Nearly 100 languages"
        }
    }

    public func understands(_ language: SpokenLanguage) -> Bool {
        switch facts.reach {
        case .english: language == .english
        case .european: language.isEuropean
        case .worldwide, .any: true
        }
    }

    public static func suggested(for language: SpokenLanguage) -> SpeechModel {
        if language == .english { return .parakeetV2 }
        return language.isEuropean ? .parakeetUltra : .cohereNano
    }

    private enum Reach { case english, european, worldwide, any }
    private typealias Facts = (title: String, summary: String, megabytes: Int, reach: Reach)

    private var facts: Facts {
        switch self {
        case .parakeetV2: ("Parakeet v2", "Fast, made for English", 470, .english)
        case .parakeetUltra: ("Parakeet Ultra", "The most accurate", 630, .european)
        case .parakeetRedux: ("Parakeet Redux", "The smallest, a little less accurate", 220, .european)
        case .parakeetUnified: ("Parakeet Unified", "Very accurate, slower on long notes", 610, .english)
        case .phonon2: ("Phonon 2", "The fastest, a little less accurate", 380, .english)
        case .cohereNano: ("Cohere Nano", "Also knows Arabic and Asian languages", 450, .worldwide)
        case .groqTurbo: ("Whisper Large v3 Turbo", "Online at Groq, the fastest", 0, .any)
        case .groqWhisper: ("Whisper Large v3", "Online at Groq, a little more accurate", 0, .any)
        }
    }
}
