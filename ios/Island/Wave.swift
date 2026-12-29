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
        .animation(.linear(duration: TalkActivity.updateSeconds), value: state.time)
        .accessibilityHidden(true)
    }
}

private struct WaveThread: Shape {
    let index: Double
    var time: Double
    var level: Double

    var animatableData: AnimatablePair<Double, Double> {
        get { AnimatablePair(time, level) }
        set { (time, level) = (newValue.first, newValue.second) }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        for step in 0...60 {
            let u = Double(step) / 60
            // The same curve as `RippleView`, the light in the app.
            let swing = pow(sin(.pi * u), 2.2) * sin(u * (10 + index * 2.6) + time * (3.2 + index * 0.7) + index * 1.3)
            let point = CGPoint(x: rect.minX + rect.width * u, y: rect.midY + swing * max(0.08, level) * rect.height / 2)
            step == 0 ? path.move(to: point) : path.addLine(to: point)
        }
        return path
    }
}
