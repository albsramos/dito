import SwiftUI

/// Dito's light as a small glowing ball that turns and swells with your voice.
/// iOS animates turning and scaling most smoothly in the island, so the colours only do that.
struct Orb: View {
    let state: TalkActivity.ContentState
    let size: Double

    var body: some View {
        ZStack {
            Circle().fill(colors[0].mix(with: .black, by: 0.8))
            layer([colors[0], .clear, colors[2], .clear], turn: 80)
            layer([colors[3], .clear, colors[1], .clear], turn: -55)
            thread(colors[4], index: 0)
            thread(colors[2], index: 1)
        }
        .frame(width: size, height: size)
        .clipShape(.circle)
        .shadow(color: colors[0].opacity(0.6), radius: 3)
        .scaleEffect(0.88 + state.level * 0.12)
        .opacity(state.level > 0 ? 1 : 0.5)
        .animation(.linear(duration: TalkActivity.updateSeconds), value: state.time)
        .accessibilityHidden(true)
    }

    private var colors: [Color] { Theme.Notch.ripple }

    private func thread(_ color: Color, index: Double) -> some View {
        let thread = OrbThread(index: index, time: state.time, level: state.level)
        return ZStack {
            thread.stroke(color.opacity(0.35), lineWidth: 3.5)
            thread.stroke(color, lineWidth: 1.2)
        }
    }

    private func layer(_ lights: [Color], turn: Double) -> some View {
        Circle()
            .fill(AngularGradient(colors: lights + [lights[0]], center: .center))
            .blur(radius: size * 0.08)
            .rotationEffect(.degrees(state.time * turn))
            .blendMode(.screen)
    }
}

private struct OrbThread: Shape {
    let index: Double
    var time: Double
    var level: Double

    var animatableData: AnimatablePair<Double, Double> {
        get { AnimatablePair(time, level) }
        set { (time, level) = (newValue.first, newValue.second) }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        for step in 0...24 {
            let u = Double(step) / 24
            let swing = sin(.pi * u) * sin(u * 5.5 + time * (3.4 + index) + index * 2.2)
            let point = CGPoint(x: rect.minX + rect.width * u, y: rect.midY + swing * level * rect.height * 0.31)
            step == 0 ? path.move(to: point) : path.addLine(to: point)
        }
        return path
    }
}
