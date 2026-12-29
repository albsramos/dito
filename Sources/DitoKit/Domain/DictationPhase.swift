/// The steps of one dictation, in order. The notch draws itself from this.
public enum DictationPhase: Equatable, Sendable {
    case idle
    /// The light has appeared on the notch, which hasn't opened yet.
    case waking
    case listening
    /// The mic is off and the final transcript is being worked out.
    case finishing
    case finished(message: String)
    case failed(message: String)

    public var isRecording: Bool { self == .waking || self == .listening }
    public var isOpen: Bool { self == .listening || self == .finishing }
}
