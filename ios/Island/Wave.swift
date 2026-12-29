import SwiftUI

/// Dito's light, as in the notch. Live Activities can't draw every frame, so each update is a new
/// shape and iOS is asked to slide from the last one to the next.
struct Wave: View {
    let state: TalkActivity.ContentState

    private static let camera = UnitPoint(x: 0.5, y: -0.4)
    private var isSwallowed: Bool { state.entrance == .swallowed }

    var body: some View {
        ZStack {
            ForEach(Array(Theme.Notch.ripple.enumerated()), id: \.offset) { index, color in
                let thread = WaveThread(index: Double(index), time: state.time, level: state.level)
                let light = LinearGradient(
                    colors: [color.opacity(0), color, color.opacity(0)], startPoint: .leading, endPoint: .trailing)
                thread.stroke(light, lineWidth: 6).blur(radius: 4).opacity(0.6)
                thread.stroke(light, lineWidth: 2)
            }
            .blendMode(.plusLighter)
        }
        .opacity(state.level > 0 ? 1 : 0.35)
        // Spirals up into the camera, which is just above.
        .scaleEffect(isSwallowed ? 0.02 : 1, anchor: Self.camera)
        .rotationEffect(.degrees(isSwallowed ? 150 : 0), anchor: Self.camera)
        .animation(.easeIn(duration: 0.45), value: state.entrance)
        .animation(.linear(duration: TalkActivity.updateSeconds), value: state.time)
        .accessibilityHidden(true)
    }
}

/// The wave beside the camera: Dito's logo, moving, with a soft round glow behind it.
struct SmallWave: View {
    let state: TalkActivity.ContentState
    let size: Double

    private var hasLanded: Bool { state.entrance.rawValue >= TalkActivity.Entrance.landed.rawValue }

    var body: some View {
        ZStack {
            Group {
                glow(Theme.Notch.ripple[0], opacity: 0.65)
                glow(Theme.Notch.ripple[2], opacity: 0.45)
                    .scaleEffect(0.8)
                    .offset(x: size * 0.16)
                    .rotationEffect(.degrees(state.time * 63))
            }
            // Only once the wave is in place.
            .scaleEffect(state.entrance == .settled ? 1 : 0)
            // The three colours of the logo. Five would be a blur at this size.
            ForEach([0, 2, 4], id: \.self) { index in
                let color = Theme.Notch.ripple[index]
                WaveThread(index: Double(index), time: state.time, level: state.level, isSmall: true)
                    .stroke(
                        LinearGradient(
                            stops: [
                                .init(color: color.opacity(0), location: 0), .init(color: color, location: 0.25),
                                .init(color: color, location: 0.75), .init(color: color.opacity(0), location: 1),
                            ],
                            startPoint: .leading, endPoint: .trailing),
                        lineWidth: 1.5)
                    .blendMode(.plusLighter)
            }
            // Comes out from behind the camera, on the right.
            .scaleEffect(hasLanded ? 1 : 0.05)
            .offset(x: hasLanded ? 0 : size)
        }
        .animation(.spring(duration: 0.5, bounce: 0.35), value: state.entrance)
        .frame(width: size, height: size)
        .opacity(state.level > 0 ? 1 : 0.5)
        .animation(.linear(duration: TalkActivity.updateSeconds), value: state.time)
        .accessibilityHidden(true)
    }

    /// Fades out completely, so it never has an edge.
    private func glow(_ color: Color, opacity: Double) -> some View {
        Circle()
            .fill(RadialGradient(
                colors: [color.opacity(opacity), color.opacity(opacity * 0.5), color.opacity(0)],
                center: .center, startRadius: 0, endRadius: size / 2))
            .scaleEffect(0.85 + state.level * 0.25)
    }
}

private struct WaveThread: Shape {
    let index: Double
    var time: Double
    var level: Double
    var isSmall = false

    var animatableData: AnimatablePair<Double, Double> {
        get { AnimatablePair(time, level) }
        set { (time, level) = (newValue.first, newValue.second) }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        for step in 0...60 {
            let u = Double(step) / 60
            // The same curve as `RippleView`, the light in the app.
            // Fewer bends when small, so you can still tell the threads apart.
            let bends = isSmall ? 6.5 + index : 10 + index * 2.6
            let swing = pow(sin(.pi * u), isSmall ? 1.4 : 2.2) * sin(u * bends + time * (3.2 + index * 0.7) + index * 1.3)
            let point = CGPoint(x: rect.minX + rect.width * u, y: rect.midY + swing * max(0.08, level) * rect.height / 2)
            step == 0 ? path.move(to: point) : path.addLine(to: point)
        }
        return path
    }
}
