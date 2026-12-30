import SwiftUI

/// Dito's five threads of light. The notch, the window and every note draw them with this.
struct WaveThreads {
    var left: Double
    var width: Double
    var centre: Double
    /// How far a thread swings from the centre at full height.
    var height: Double
    var strength = 1.0
    var lineWidth = 2.0
    /// How many faint layers make the glow. Small waves look the same with fewer.
    var rings = 11
    /// How far the glow reaches.
    var glow = 1.0
    /// More than 1 packs in more swings.
    var density = 1.0
    var isOnLight = false
    /// The height at a place from 0 to 1.
    var shape: (Double) -> Double = { pow(sin(.pi * $0), 2.2) }

    func draw(in context: inout GraphicsContext, time: Double) {
        guard strength > 0.004, width > 4 else { return }
        // Light adds up on black. On white it would vanish, so the threads are inked over each other instead.
        context.blendMode = isOnLight ? .normal : .plusLighter
        for (index, color) in (isOnLight ? Theme.waveOnLight : Theme.Notch.ripple).enumerated() {
            let k = Double(index)
            func swing(_ u: Double) -> Double {
                let turn: Double = u * (10 + k * 2.6) * density + time * (3.2 + k * 0.7) + k * 1.3
                return shape(u) * sin(turn)
            }
            var path = Path()
            let steps = Int(min(110, max(40, width / 2)))
            for step in 0...steps {
                let u = Double(step) / Double(steps)
                let point = CGPoint(x: left + width * u, y: centre + swing(u) * height)
                step == 0 ? path.move(to: point) : path.addLine(to: point)
            }
            // The line glows along its length, most where it swings highest.
            let light = shading((0...40).map { step in
                let u = Double(step) / 40
                return .init(color: color.opacity(pow(sin(.pi * u), 2) * (0.25 + 0.75 * pow(swing(u), 2))), location: u)
            })
            // Many faint layers, each a little wider, so the light falls away with no edge to see.
            let share = 0.13 * 11 / Double(rings) * strength * (isOnLight ? 0.5 : 1)
            for ring in 1...rings {
                let reach = Double(ring) * 12 / Double(rings + 1)
                context.opacity = share * pow(1 - reach / 12, 1.6)
                context.stroke(path, with: light, lineWidth: lineWidth + reach * reach * 0.15 * glow)
            }
            context.opacity = 0.9 * strength
            context.stroke(path, with: shading([
                .init(color: color.opacity(0), location: 0), .init(color: color, location: 0.5),
                .init(color: color.opacity(0), location: 1)
            ]), lineWidth: lineWidth)
        }
    }

    private func shading(_ stops: [Gradient.Stop]) -> GraphicsContext.Shading {
        .linearGradient(
            Gradient(stops: stops), startPoint: CGPoint(x: left, y: 0), endPoint: CGPoint(x: left + width, y: 0))
    }
}
