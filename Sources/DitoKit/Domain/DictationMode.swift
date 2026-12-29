/// What happens to the words once you finish talking.
public enum DictationMode: String, Codable, CaseIterable, Sendable {
    case dictate
    case note

    public var title: String {
        switch self {
        case .dictate: "Dictate"
        case .note: "Note"
        }
    }

    public var hint: String {
        switch self {
        case .dictate: "Listening. Types exactly what you say"
        case .note: "Listening. Saves to history only"
        }
    }

    /// Whether the text goes into the app you're using, as well as into history.
    public var isTyped: Bool { self == .dictate }
}
