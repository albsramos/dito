/// What macOS has to allow before Dito can hear you and type for you.
public enum Permission: String, CaseIterable, Identifiable, Sendable {
    case microphone, accessibility

    public enum Status: Sendable {
        case allowed, denied
        /// macOS hasn't asked yet. Until it does, Dito isn't in the System Settings list.
        case notAsked
    }

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .microphone: "Microphone"
        case .accessibility: "Accessibility"
        }
    }

    public var purpose: String {
        switch self {
        case .microphone: "To hear you, only while you dictate."
        case .accessibility: "To type for you. Without it, Dito copies the words and you paste them."
        }
    }
}
