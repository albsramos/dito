import SwiftUI

/// Dito's threads of light curled up into a small loop, for the space beside the camera.
/// Each thread keeps its shape and only turns and grows, because iOS animates that smoothly in the island.
struct Loop: View {
    let state: TalkActivity.ContentState
    let size: Double

    var body: some View {
        ZStack {
            thread(Theme.Notch.ripple[0], turn: 85, start: 0, scale: 1)
            thread(Theme.Notch.ripple[2], turn: -65, start: 40, scale: 0.94)
            thread(Theme.Notch.ripple[4], turn: 45, start: 80, scale: 0.76)
        }
        .frame(width: size, height: size)
        .scaleEffect(0.78 + state.level * 0.22)
        .opacity(state.level > 0 ? 1 : 0.5)
        .animation(.linear(duration: TalkActivity.updateSeconds), value: state.time)
        .accessibilityHidden(true)
    }

    private func thread(_ color: Color, turn: Double, start: Double, scale: Double) -> some View {
        ZStack {
            LoopThread().stroke(color.opacity(0.5), lineWidth: 3).blur(radius: 2)
            LoopThread().stroke(color, lineWidth: 1.5)
        }
        .scaleEffect(scale)
        .rotationEffect(.degrees(start + state.time * turn))
        .blendMode(.plusLighter)
    }
}

/// A circle with three soft bumps, so you can see it turn.
private struct LoopThread: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let radius = min(rect.width, rect.height) / 2 / 1.3
        for step in 0...72 {
            let angle = Double(step) / 72 * 2 * .pi
            let reach = radius * (1 + 0.22 * cos(3 * angle))
            let point = CGPoint(x: rect.midX + cos(angle) * reach, y: rect.midY + sin(angle) * reach)
            step == 0 ? path.move(to: point) : path.addLine(to: point)
        }
        path.closeSubpath()
        return path
    }
}
