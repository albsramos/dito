import ActivityKit
import Foundation

/// What the Dynamic Island and the Lock Screen show during a dictation.
struct TalkActivity: ActivityAttributes {
    enum Step: String, Codable, Hashable {
        /// The first seconds, while the island shows only the wave.
        case starting
        case listening, paused, finishing, done, failed
    }

    /// How often the island gets a new wave.
    static let updateSeconds = 0.5

    struct ContentState: Codable, Hashable {
        var step = Step.starting
        /// The newest words, or what went wrong.
        var words = ""
        /// How loud you are, from 0 to 1. Zero while the mic is off.
        var level = 0.5
        /// Moves the wave along.
        var time = 0.0
        /// When the clock would have started if there had been no pauses.
        var startedAt = Date()
    }
}
