public enum SpokenLanguage: String, CaseIterable, Identifiable, Sendable {
    case english, portuguese, spanish, french, german, italian

    public var id: String { rawValue }
    public var title: String { rawValue.capitalized }
}

/// The speech models you can download. All of them run on this Mac.
public enum SpeechModel: String, CaseIterable, Identifiable, Sendable {
    case parakeetV2 = "v2"
    case parakeetUltra = "ultra"
    case parakeetRedux = "redux"

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .parakeetV2: "Parakeet v2"
        case .parakeetUltra: "Parakeet Ultra"
        case .parakeetRedux: "Parakeet Redux"
        }
    }

    public var summary: String {
        switch self {
        case .parakeetV2: "Fast, made for English"
        case .parakeetUltra: "The most accurate across languages"
        case .parakeetRedux: "Smallest download, a little less accurate"
        }
    }

    public var coverage: String { self == .parakeetV2 ? "English only" : "25 European languages" }

    public var downloadSize: String {
        switch self {
        case .parakeetV2: "About 470 MB"
        case .parakeetUltra: "About 630 MB"
        case .parakeetRedux: "About 220 MB"
        }
    }

    public func understands(_ language: SpokenLanguage) -> Bool {
        self != .parakeetV2 || language == .english
    }

    public static func suggested(for language: SpokenLanguage) -> SpeechModel {
        language == .english ? .parakeetV2 : .parakeetUltra
    }
}
