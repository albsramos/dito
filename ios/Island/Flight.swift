import SwiftUI

/// The open island's wave on its way to the small island: it lifts up on the right, runs over the top
/// and comes down on the left. `state.flight` says how far it has got.
struct Flight: View {
    let state: TalkActivity.ContentState

    private static let pieces = 12

    var body: some View {
        ZStack {
            ForEach(Array(Theme.Notch.ripple.enumerated()), id: \.offset) { index, color in
                // The small wave has three threads, so two fade on the way.
                let opacity = index.isMultiple(of: 2) ? 1 : 1 - Double.smooth(state.flight / 0.55)
                // In pieces, because a gradient can't follow a line that turns back on itself.
                ForEach(0..<Self.pieces, id: \.self) { piece in
                    let thread = FlightThread(
                        index: Double(index), piece: piece, pieces: Self.pieces,
                        time: state.time, level: state.level, flight: state.flight)
                    let light = sin(.pi * (Double(piece) + 0.5) / Double(Self.pieces)) * opacity
                    thread.stroke(color, lineWidth: 6).blur(radius: 4).opacity(light * 0.5)
                    thread.stroke(color, lineWidth: 2).opacity(light)
                }
            }
            .blendMode(.plusLighter)
        }
        .animation(.linear(duration: state.slideSeconds), value: state.time)
        .accessibilityHidden(true)
    }
}

/// One piece of one thread.
private struct FlightThread: Shape {
    let index: Double
    let piece: Int
    let pieces: Int
    var time: Double
    var level: Double
    var flight: Double

    var animatableData: AnimatablePair<Double, AnimatablePair<Double, Double>> {
        get { AnimatablePair(time, AnimatablePair(level, flight)) }
        set { (time, level, flight) = (newValue.first, newValue.second.first, newValue.second.second) }
    }

    func path(in rect: CGRect) -> Path {
        let route = Route(rect: rect)
        // The right end leaves first and the rest follows it.
        let head = rect.width + (route.length - rect.width) * .smooth(flight / 0.8)
        let tail = (route.length - Route.landingWidth) * .smooth((flight - 0.04) / 0.96)
        let lift = Double.smooth(flight / 0.32)
        let steps = 6
        var path = Path()
        for step in 0...steps {
            let u = (Double(piece) + Double(step) / Double(steps)) / Double(pieces)
            let distance = tail + (head - tail) * u
            let (point, direction) = route.position(at: distance)
            // Before it lifts, the wave is a straight line.
            let x = rect.minX + distance + (point.x - rect.minX - distance) * lift
            let y = rect.midY + (point.y - rect.midY) * lift
            // Almost flat over the top, where there is hardly any room.
            let room = 1 - 0.92 * Double.smooth((distance - route.turn) / 60)
            let swing = pow(sin(.pi * u), 2.2) * sin(u * (10 + index * 2.6) + time * (3.2 + index * 0.7) + index * 1.3)
            // Lands as the small wave, which runs the other way because the thread arrives backwards.
            let small = pow(sin(.pi * u), 1.4) * sin((1 - u) * (6.5 + index) + time * (3.2 + index * 0.7) + index * 1.3)
            let landing = Double.smooth((distance - route.length + 43) / 32)
            let loudness = max(0.08, level)
            let height = swing * loudness * rect.height / 2 * room * (1 - landing)
                - small * loudness * Route.landingWidth / 2 * landing
            let position = CGPoint(x: x - direction.dy * height, y: y + direction.dx * height)
            step == 0 ? path.move(to: position) : path.addLine(to: position)
        }
        return path
    }
}

/// Along the wave, round to the right, left over the top edge, then down beside the camera.
private struct Route {
    static let landingWidth = 32.0
    /// From the top of the wave to the top edge of the island.
    private static let roomAbove = 38.0
    /// Keeps clear of the counter.
    private static let roomForCounter = 62.0

    /// How far along the turn starts.
    let turn: Double
    let length: Double
    private let rect: CGRect
    private let radius: Double

    init(rect: CGRect) {
        self.rect = rect
        radius = (rect.height / 2 + Self.roomAbove) / 2
        turn = rect.width - radius - Self.roomForCounter
        // The small wave starts 100 points left of the camera.
        length = turn + .pi * radius + turn - (rect.width / 2 - 100)
    }

    func position(at distance: Double) -> (CGPoint, CGVector) {
        if distance < turn { return (CGPoint(x: rect.minX + distance, y: rect.midY), CGVector(dx: 1, dy: 0)) }
        let angle = (distance - turn) / radius
        if angle < .pi {
            let point = CGPoint(x: rect.minX + turn + sin(angle) * radius, y: rect.midY - radius + cos(angle) * radius)
            return (point, CGVector(dx: cos(angle), dy: -sin(angle)))
        }
        let x = turn - (distance - turn - .pi * radius)
        let drop = 14.5 * Double.smooth((rect.width / 2 - 42 - x) / 44)
        return (CGPoint(x: rect.minX + x, y: rect.midY - radius * 2 + drop), CGVector(dx: -1, dy: 0))
    }
}

private extension Double {
    /// From 0 to 1, starting and stopping gently.
    static func smooth(_ value: Double) -> Double {
        let x = min(1, max(0, value))
        return x * x * (3 - 2 * x)
    }
}
