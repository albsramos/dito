import SwiftUI

/// Dito's light, as in the notch. Live Activities can't draw every frame, so each update is a new
/// shape and iOS is asked to slide from the last one to the next.
struct Wave: View {
    let state: TalkActivity.ContentState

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
        .animation(.linear(duration: state.slideSeconds), value: state.time)
        .accessibilityHidden(true)
    }
}

/// The wave beside the camera: Dito's logo, moving, with a soft round glow behind it.
struct SmallWave: View {
    let state: TalkActivity.ContentState
    let size: Double

    private var isGlowing: Bool { state.isSettled || state.flight == 1 }
    /// Hidden only while the open island's wave is on its way here.
    private var hasLanded: Bool { !state.isFlying || state.flight > 0.7 }

    var body: some View {
        ZStack {
            Group {
                glow(Theme.Notch.ripple[0], opacity: 0.65)
                glow(Theme.Notch.ripple[2], opacity: 0.45)
                    .scaleEffect(0.7)
                    .offset(x: size * 0.13)
                    .rotationEffect(.degrees(state.time * 63))
            }
            // Only once the wave is in place.
            .scaleEffect(isGlowing ? 1 : 0)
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
            // Comes down from the top edge, on the right.
            .scaleEffect(hasLanded ? 1 : 0.05)
            .offset(x: hasLanded ? 0 : size, y: hasLanded ? 0 : -size * 0.4)
        }
        .animation(.spring(duration: 0.5, bounce: 0.2), value: hasLanded)
        .animation(.easeOut(duration: 0.6), value: isGlowing)
        .frame(width: size, height: size)
        .opacity(state.level > 0 ? 1 : 0.5)
        .animation(.linear(duration: state.slideSeconds), value: state.time)
        .accessibilityHidden(true)
    }

    /// Fades out completely and stays inside the frame, where iOS would cut it off, so it never has an edge.
    private func glow(_ color: Color, opacity: Double) -> some View {
        Circle()
            .fill(RadialGradient(
                colors: [color.opacity(opacity), color.opacity(opacity * 0.5), color.opacity(0)],
                center: .center, startRadius: 0, endRadius: size / 2))
            .scaleEffect(0.75 + state.level * 0.25)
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
