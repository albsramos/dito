import ActivityKit
import Foundation

/// What the Dynamic Island and the Lock Screen show during a dictation.
struct TalkActivity: ActivityAttributes {
    enum Step: String, Codable, Hashable { case listening, paused, finishing, done, failed }

    /// How often the island gets a new wave.
    static let updateSeconds = 0.5
    /// A little more often while the wave flies, because it moves so far. iOS slides from one to the next,
    /// and skips them all when they come much faster than this.
    static let flightUpdateSeconds = 0.4

    struct ContentState: Codable, Hashable {
        var step = Step.listening
        /// How far the wave has got on its way from the open island to the small one, from 0 to 1.
        var flight = 0.0
        /// The wave is in place: the glow appears behind it, and the open island shows words and buttons.
        var isSettled = false
        /// The newest words, or what went wrong.
        var words = ""
        /// How loud you are, from 0 to 1. Zero while the mic is off.
        var level = 0.5
        /// Moves the wave along.
        var time = 0.0
        /// When the clock would have started if there had been no pauses.
        var startedAt = Date()

        var isFlying: Bool { flight > 0 && !isSettled }
        /// How long until the next update, so one slides into the next.
        var slideSeconds: Double { isFlying && flight < 1 ? TalkActivity.flightUpdateSeconds : TalkActivity.updateSeconds }
    }
}
