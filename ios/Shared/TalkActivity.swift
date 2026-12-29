import ActivityKit
import Foundation

/// What the Dynamic Island and the Lock Screen show during a dictation.
struct TalkActivity: ActivityAttributes {
    enum Step: String, Codable, Hashable { case listening, paused, finishing, done, failed }

    /// How often the island gets a new wave.
    static let updateSeconds = 0.5

    struct ContentState: Codable, Hashable {
        var step = Step.listening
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
