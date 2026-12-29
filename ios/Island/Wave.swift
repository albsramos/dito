import SwiftUI

/// Dito's light, as in the notch. Live Activities can't draw every frame, so each update is a new
/// shape and iOS is asked to slide from the last one to the next.
struct Wave: View {
    enum Place {
        /// One long wave, tallest in the middle.
        case whole
        /// Beside the camera, fading out before it.
        case left, right
    }

    let state: TalkActivity.ContentState
    let place: Place
    let height: Double

    var body: some View {
        ZStack {
            ForEach(Array(Theme.Notch.ripple.enumerated()), id: \.offset) { index, color in
                let thread = WaveThread(place: place, index: Double(index), time: state.time, level: state.level)
                let light = LinearGradient(
                    colors: [color.opacity(0), color, color.opacity(0)], startPoint: .leading, endPoint: .trailing)
                thread.stroke(light, lineWidth: place == .whole ? 6 : 4).blur(radius: 4).opacity(0.6)
                thread.stroke(light, lineWidth: place == .whole ? 2 : 1.5)
            }
            .blendMode(.plusLighter)
        }
        .frame(height: height)
        .opacity(state.level > 0 ? 1 : 0.35)
        .animation(.linear(duration: TalkActivity.updateSeconds), value: state.time)
        .accessibilityHidden(true)
    }
}

private struct WaveThread: Shape {
    let place: Wave.Place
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
            let point = CGPoint(x: rect.minX + rect.width * u, y: rect.midY + swing(u) * max(0.08, level) * rect.height / 2)
            step == 0 ? path.move(to: point) : path.addLine(to: point)
        }
        return path
    }

    /// From -1 to 1. `whole` matches `RippleView`, the light in the app.
    private func swing(_ u: Double) -> Double {
        switch place {
        case .whole: pow(sin(.pi * u), 2.2) * sin(u * (10 + index * 2.6) + time * (3.2 + index * 0.7) + index * 1.3)
        case .left: sin(.pi * u) * sin(u * 5.5 + index * 1.9 + time * (3 + index))
        case .right: sin(.pi * u) * sin(u * 5.5 + 2 + index * 1.9 + time * (3 + index))
        }
    }
}
