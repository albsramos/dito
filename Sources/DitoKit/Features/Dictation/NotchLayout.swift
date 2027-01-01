import CoreGraphics

/// Sizes of the black shape for each step, worked out from the real notch.
struct NotchLayout: Equatable {
    /// The physical notch, or a stand-in on screens without one.
    var notch: CGSize
    var hasNotch: Bool

    static let withoutNotch = NotchLayout(notch: CGSize(width: 180, height: 24), hasNotch: false)

    /// Large enough for every step, so the window never clips the animation or its shadow.
    var windowSize: CGSize { CGSize(width: 640, height: notch.height + 236) }

    /// `isOpen` keeps it large at the end, when there's something to read.
    func size(for phase: DictationPhase, isOpen: Bool = false) -> CGSize {
        switch phase {
        case .finished where isOpen: CGSize(width: 560, height: notch.height + 186)
        case .idle: hasNotch ? notch : CGSize(width: notch.width, height: 0)
        case .waking: CGSize(width: notch.width + 30, height: notch.height + 10)
        case .listening, .paused, .finishing: CGSize(width: 560, height: notch.height + 186)
        case .finished, .failed: CGSize(width: 340, height: notch.height + 38)
        }
    }
}
