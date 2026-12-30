import Testing

@testable import DitoKit

struct WaveMotionTests {
    /// Where the wave is after `seconds` at a steady frame rate.
    private func run(_ motion: WaveMotion = WaveMotion(), from start: Double = 0, seconds: Double, rate: Double, level: Double = 0.5) -> [Double] {
        (0...Int((seconds * rate).rounded())).map { frame in
            motion.advance(to: start + Double(frame) / rate, isActive: true, level: level)
            return motion.presence
        }
    }

    @Test func appearsWithoutAJump() {
        let presence = run(seconds: 2, rate: 60)
        #expect(presence[1] < 0.02)
        let steps = zip(presence.dropFirst(), presence).map { $0 - $1 }
        #expect(steps.allSatisfy { $0 >= 0 && $0 < 0.06 })
        #expect(presence.last! > 0.99 && presence.last! <= 1)
    }

    @Test func movesTheSameAtEveryFrameRate() {
        let slow = WaveMotion(), fast = WaveMotion()
        _ = run(slow, seconds: 0.5, rate: 60)
        _ = run(fast, seconds: 0.5, rate: 120)
        #expect(abs(slow.presence - fast.presence) < 0.001)
        #expect(abs(slow.loudness - fast.loudness) < 0.01)
    }

    @Test func carriesOnCalmlyAfterAStall() {
        let motion = WaveMotion()
        _ = run(motion, seconds: 0.1, rate: 60)
        let before = (motion.presence, motion.time)
        motion.advance(to: 0.7, isActive: true, level: 0.5)
        #expect(motion.presence - before.0 < 0.1)
        #expect(motion.time - before.1 < 0.04)
    }

    @Test func breathesOnceBeforeYouTalkAndFadesAway() {
        let motion = WaveMotion()
        _ = run(motion, seconds: 0.5, rate: 60, level: 0)
        #expect(motion.loudness > 0.3)
        _ = run(motion, from: 0.5, seconds: 4, rate: 60, level: 0)
        #expect(abs(motion.loudness - 0.16) < 0.02)
        for frame in 1...90 { motion.advance(to: 4.5 + Double(frame) / 60, isActive: false, level: 0) }
        #expect(motion.presence < 0.004)
    }
}
