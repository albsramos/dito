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

        for (index, color) in Theme.Notch.ripple.enumerated() {
            let k = Double(index)
            func swing(_ u: Double) -> Double {
                pow(sin(.pi * u), 2.2) * sin(u * (10 + k * 2.6) + time * (3.2 + k * 0.7) + k * 1.3)
            }
            func shading(_ stops: [Gradient.Stop]) -> GraphicsContext.Shading {
                .linearGradient(
                    Gradient(stops: stops),
                    startPoint: CGPoint(x: left, y: 0), endPoint: CGPoint(x: left + width, y: 0))
            }
            var path = Path()
            for step in 0...110 {
                let u = Double(step) / 110
                let point = CGPoint(x: left + width * u, y: centre + swing(u) * loudness * room * 31)
                step == 0 ? path.move(to: point) : path.addLine(to: point)
            }

            // The line glows along its length, most where it swings highest.
            let glow = shading((0...40).map { step in
                let u = Double(step) / 40
                let heat = pow(sin(.pi * u), 2) * (0.25 + 0.75 * pow(swing(u), 2))
                return Gradient.Stop(color: color.opacity(heat), location: u)
            })
            // Many faint layers, each a little wider, so the light falls away with no edge to see.
            for ring in 1...11 {
                let ring = Double(ring)
                context.opacity = 0.13 * pow(1 - ring / 12, 1.6) * strength
                context.stroke(path, with: glow, lineWidth: 2 + ring * ring * 0.15)
            }
            context.opacity = 0.9 * strength
            let line = shading([
                .init(color: color.opacity(0), location: 0), .init(color: color, location: 0.5),
                .init(color: color.opacity(0), location: 1)
            ])
            context.stroke(path, with: line, lineWidth: 2)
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
