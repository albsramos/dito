import ActivityKit
import Foundation

/// What the Dynamic Island and the Lock Screen show during a dictation.
struct TalkActivity: ActivityAttributes {
    enum Step: String, Codable, Hashable { case listening, paused, finishing, done, failed }

    struct ContentState: Codable, Hashable {
        var step = Step.listening
        /// The newest words, or what went wrong.
        var words = ""
        /// Heights of the wave, from 0 to 1.
        var wave = [Double](repeating: 0.1, count: Self.bars)
        /// When the clock would have started if there had been no pauses.
        var startedAt = Date()

        static let bars = 27
    }
}
