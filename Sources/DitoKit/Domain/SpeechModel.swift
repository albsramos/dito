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

/// The speech models you can download. All of them run on this Mac.
public enum SpeechModel: String, CaseIterable, Identifiable, Sendable {
    case parakeetV2 = "v2"
    case parakeetUltra = "ultra"
    case parakeetRedux = "redux"
    case parakeetUnified = "unified"
    case barkClean = "bark-clean"
    case phonon2 = "phonon-2"
    case phonon25 = "phonon-2.5"
    case cohereNano = "cohere-nano"

    public var id: String { rawValue }
    public var title: String { facts.title }
    public var summary: String { facts.summary }
    public var downloadSize: String { "About \(facts.megabytes) MB" }

    public var coverage: String {
        switch facts.reach {
        case .english: "English only"
        case .european: "25 European languages"
        case .worldwide: "14 languages"
        }
    }

    public func understands(_ language: SpokenLanguage) -> Bool {
        switch facts.reach {
        case .english: language == .english
        case .european: language.isEuropean
        case .worldwide: true
        }
    }

    public static func suggested(for language: SpokenLanguage) -> SpeechModel {
        if language == .english { return .parakeetV2 }
        return language.isEuropean ? .parakeetUltra : .cohereNano
    }

    private enum Reach { case english, european, worldwide }
    private typealias Facts = (title: String, summary: String, megabytes: Int, reach: Reach)

    private var facts: Facts {
        switch self {
        case .parakeetV2: ("Parakeet v2", "Fast, made for English", 470, .english)
        case .parakeetUltra: ("Parakeet Ultra", "The most accurate across European languages", 630, .european)
        case .parakeetRedux: ("Parakeet Redux", "Smallest download, a little less accurate", 220, .european)
        case .parakeetUnified: ("Parakeet Unified", "Very accurate, slower on long notes", 610, .english)
        case .barkClean: ("Bark Clean", "Leaves out ums, false starts and repeated words", 450, .english)
        case .phonon2: ("Phonon 2", "The fastest, a little less accurate", 380, .english)
        case .phonon25: ("Phonon 2.5", "Close to Ultra in a smaller download", 360, .european)
        case .cohereNano: ("Cohere Nano", "Also knows Arabic and Asian languages", 450, .worldwide)
        }
    }
}
