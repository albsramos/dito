import SwiftUI

/// The day as one line of light, with a swell for every note. While you talk in the window, it becomes the live wave.
struct DayLine: View {
    let shape: DayShape
    let picked: Set<UUID>
    let pointed: Set<UUID>
    let isLive: Bool
    let level: () -> Float
    let onPick: (Set<UUID>) -> Void
    let onPoint: (Set<UUID>) -> Void

    @State private var motion = DayLineMotion()
    @State private var width = 0.0
    @State private var isAsleep = false
    @Environment(\.isWindowActive) private var isWindowActive
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var isMotionReduced

    private static let inset = 22.0

    /// Anything that has to be drawn, even while you use another app.
    private struct Wake: Equatable {
        let shape: DayShape
        let picked: Set<UUID>
        let isAwake: Bool
    }

    var body: some View {
        let heights = shape.heights(picked: picked)
        let lights = shape.lights(on: pointed.isEmpty ? picked : pointed)
        TimelineView(.animation(minimumInterval: isLive ? nil : 1 / 30, paused: isAsleep || isMotionReduced)) { timeline in
            Canvas { context, size in
                if isMotionReduced {
                    motion.settle(heights: heights, lights: lights, isLive: isLive)
                } else {
                    motion.advance(
                        to: timeline.date.timeIntervalSinceReferenceDate, heights: heights, lights: lights, isLive: isLive,
                        level: Double(level()))
                }
                draw(in: &context, size: size)
            }
        }
        .onGeometryChange(for: Double.self) { $0.size.width } action: { width = $0 }
        .contentShape(.rect)
        .onTapGesture { if !isLive { onPick(notes(at: $0.x)) } }
        .onContinuousHover { phase in
            if case .active(let point) = phase, !isLive { onPoint(notes(at: point.x)) } else { onPoint([]) }
        }
        .task(id: Wake(shape: shape, picked: picked, isAwake: isWindowActive || isLive)) {
            isAsleep = false
            guard !isWindowActive, !isLive else { return }
            // An open window costs no battery while you use another app.
            try? await Task.sleep(for: .seconds(2))
            if !Task.isCancelled { isAsleep = true }
        }
        .accessibilityHidden(true)
    }

    private func notes(at x: Double) -> Set<UUID> {
        guard width > Self.inset * 2 else { return [] }
        return shape.notes(near: (x - Self.inset) / (width - Self.inset * 2))
    }

    private func draw(in context: inout GraphicsContext, size: CGSize) {
        let live = motion.live
        // Between notes it keeps to the margins. Live, it runs past the edges.
        let edge = Self.inset * (1 - live) - 12 * live
        let calm = size.height * 0.4 * (1 - live)
        WaveThreads(
            left: edge, width: size.width - edge * 2, centre: size.height / 2,
            height: calm + motion.loudness * size.height * 0.46 * live, strength: motion.presence,
            lineWidth: 1.4 + 0.6 * live, rings: 5, glow: 0.45 + 0.55 * live, density: (size.width > 1000 ? 4 : 3.2) * (1 - live) + live,
            isOnLight: scheme == .light, steps: max(DayShape.steps, Int(min(900, size.width / 4))),
            shape: { DayLineMotion.value(at: $0, in: motion.heights) },
            light: { DayLineMotion.value(at: $0, in: motion.lights) }
        ).draw(in: &context, time: motion.time)
    }
}

/// Lets the line flow from one shape into the next: another day, a new note, a picked swell or your voice.
private final class DayLineMotion {
    private(set) var heights = [Double](repeating: 0, count: DayShape.steps + 1)
    private(set) var lights = [Double](repeating: 0.85, count: DayShape.steps + 1)
    private(set) var time = 1.0
    private(set) var presence = 0.0
    private(set) var loudness = 0.0
    var live: Double { talking.value }

    private let wave = WaveMotion()
    private var talking = Spring()

    private static let liveHeights = (0...DayShape.steps).map { pow(sin(.pi * Double($0) / Double(DayShape.steps)), 2.2) }
    private static let liveLights = (0...DayShape.steps).map { sin(.pi * Double($0) / Double(DayShape.steps)) }

    func advance(to now: Double, heights: [Double], lights: [Double], isLive: Bool, level: Double) {
        wave.advance(to: now, isActive: true, level: isLive ? level : 0)
        talking.move(toward: isLive ? 1 : 0, speed: 6, for: wave.step)
        time += wave.step * (0.45 + 0.75 * live)
        (presence, loudness) = (min(1, wave.presence), wave.loudness)
        let share = 1 - exp(-7 * wave.step)
        ease(&self.heights, toward: isLive ? Self.liveHeights : heights, by: share)
        ease(&self.lights, toward: isLive ? Self.liveLights : lights, by: share)
    }

    /// Straight to the end, for people who turned animations off.
    func settle(heights: [Double], lights: [Double], isLive: Bool) {
        self.heights = isLive ? Self.liveHeights : heights
        self.lights = isLive ? Self.liveLights : lights
        talking.value = isLive ? 1 : 0
        (presence, loudness) = (1, 0.5)
    }

    private func ease(_ values: inout [Double], toward targets: [Double], by share: Double) {
        for index in values.indices { values[index] += (targets[index] - values[index]) * share }
    }

    static func value(at place: Double, in values: [Double]) -> Double {
        let position = min(1, max(0, place)) * Double(values.count - 1)
        let index = min(values.count - 2, Int(position))
        return values[index] + (values[index + 1] - values[index]) * (position - Double(index))
    }
}
