import ActivityKit
import Foundation

/// What the Dynamic Island and the Lock Screen show during a dictation.
struct TalkActivity: ActivityAttributes {
    enum Step: String, Codable, Hashable { case listening, paused, finishing, done, failed }

    /// How the wave gets from the open island to its place beside the camera, one update at a time.
    enum Entrance: Int, Codable, Hashable {
        /// The long wave, on its own.
        case wide
        /// The camera pulls it in.
        case swallowed
        /// It comes out on the left.
        case landed
        /// The glow appears behind it, and the open island shows words and buttons.
        case settled
    }

    /// How often the island gets a new wave.
    static let updateSeconds = 0.5

    struct ContentState: Codable, Hashable {
        var step = Step.listening
        var entrance = Entrance.wide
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
