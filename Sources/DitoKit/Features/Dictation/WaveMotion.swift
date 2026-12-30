import Foundation

/// How present, how loud and how far along the wave is.
/// It counts time, not frames, so it moves the same on every screen and carries on calmly after a hiccup.
final class WaveMotion {
    /// 0 is gone, 1 is stretched out at full brightness.
    var presence: Double { shown.value }
    var loudness: Double { heard.value + swell.value }
    private(set) var time = 0.0
    /// How long the last move took.
    private(set) var step = 0.0

    private var shown = Spring()
    private var heard = Spring()
    /// One breath as the notch opens, so the wave is alive before you say a word.
    private var swell = Spring()
    private var last: Double?
    private var isActive = false

    /// The longest step it takes at once. After a stall it continues from where it was.
    private static let longestStep = 1.0 / 30

    func advance(to now: Double, isActive: Bool, level: Double) {
        step = min(Self.longestStep, max(0, now - (last ?? now)))
        last = now
        time += step
        if isActive, !self.isActive, presence < 0.1 { swell.velocity = 1.7 }
        self.isActive = isActive
        shown.move(toward: isActive ? 1 : 0, speed: isActive ? 7 : 10, for: step)
        let target = isActive ? 0.16 + 0.84 * level : 0
        heard.move(toward: target, speed: target > heard.value ? 18 : 8, for: step)
        swell.move(toward: 0, speed: 2.1, for: step)
    }
}

/// Reaches its target without a jolt and without swinging past it.
struct Spring {
    var value = 0.0
    var velocity = 0.0

    mutating func move(toward target: Double, speed: Double, for step: Double) {
        let distance = value - target
        let pull = (velocity + speed * distance) * step
        let decay = exp(-speed * step)
        value = target + (distance + pull) * decay
        velocity = (velocity - speed * pull) * decay
    }
}
