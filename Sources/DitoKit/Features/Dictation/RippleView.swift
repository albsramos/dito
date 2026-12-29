import SwiftUI

/// Threads of light that move with your voice.
/// They sit on the notch's lower edge at first and settle below the camera as it opens.
struct RippleView: View {
    let notchHeight: CGFloat
    let isActive: Bool
    let level: () -> Float

    @State private var smoother = LevelSmoother()
    @Environment(\.accessibilityReduceMotion) private var isMotionReduced

    var body: some View {
        TimelineView(.animation(paused: !isActive && smoother.isSettled)) { timeline in
            Canvas { context, size in
                let target = isActive ? (isMotionReduced ? 0.5 : 0.16 + 0.84 * Double(level())) : 0
                let loudness = smoother.next(toward: target)
                let time = isMotionReduced ? 1 : timeline.date.timeIntervalSinceReferenceDate
                draw(in: &context, size: size, loudness: loudness, time: time)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func draw(in context: inout GraphicsContext, size: CGSize, loudness: Double, time: Double) {
        guard loudness > 0.01, size.width > 40 else { return }
        let centre = min(size.height - 7, notchHeight + 36)
        let room = min(1, max(0.06, (size.height - notchHeight - 6) / 90))
        let left = 8.0
        let width = size.width - 16
        context.blendMode = .plusLighter
        let strength = min(1, loudness * 7)

        let threads = Theme.Notch.ripple.enumerated().map { index, color in
            let k = Double(index)
            var path = Path()
            for step in 0...110 {
                let u = Double(step) / 110
                let envelope = pow(sin(.pi * u), 2.2)
                let wave = sin(u * (10 + k * 2.6) + time * (3.2 + k * 0.7) + k * 1.3)
                let point = CGPoint(x: left + width * u, y: centre + envelope * loudness * room * 31 * wave)
                step == 0 ? path.move(to: point) : path.addLine(to: point)
            }
            return (path: path, color: color)
        }

        func shading(_ color: Color, _ stops: [(at: Double, opacity: Double)]) -> GraphicsContext.Shading {
            .linearGradient(
                Gradient(stops: stops.map { Gradient.Stop(color: color.opacity($0.opacity), location: $0.at) }),
                startPoint: CGPoint(x: left, y: 0), endPoint: CGPoint(x: left + width, y: 0))
        }

        // A soft glow, strongest in the middle and louder with your voice.
        context.opacity = strength * (0.45 + 0.55 * loudness)
        context.drawLayer { glow in
            glow.addFilter(.blur(radius: 7))
            glow.blendMode = .plusLighter
            for thread in threads {
                let light = shading(thread.color, [(0, 0), (0.22, 0.05), (0.36, 0.4), (0.5, 1), (0.64, 0.4), (0.78, 0.05), (1, 0)])
                glow.stroke(thread.path, with: light, lineWidth: 5)
            }
        }
        for thread in threads {
            context.opacity = 0.95 * strength
            context.stroke(thread.path, with: shading(thread.color, [(0, 0), (0.5, 1), (1, 0)]), lineWidth: 2)
        }
    }
}

/// Eases between loudness readings so the light flows instead of jumping.
private final class LevelSmoother {
    private var value = 0.0
    var isSettled: Bool { value < 0.01 }

    func next(toward target: Double) -> Double {
        value += (target - value) * (target > value ? 0.22 : 0.09)
        return value
    }
}
