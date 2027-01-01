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
    /// Points along each thread. Nil picks enough for the width.
    var steps: Int?
    /// The height at a place from 0 to 1.
    var shape: (Double) -> Double = { pow(sin(.pi * $0), 2.2) }
    /// The brightness at a place from 0 to 1. Without it, the threads fade towards both ends.
    var light: ((Double) -> Double)?
    /// Grey threads, for the day line outside a selected range.
    var isMuted = false

    func draw(in context: inout GraphicsContext, time: Double) {
        guard strength > 0.004, width > 4 else { return }
        // Light adds up on black. On white it would vanish, so the threads are inked over each other instead.
        context.blendMode = isOnLight ? .normal : .plusLighter
        for (index, color) in colors.enumerated() {
            let k = Double(index)
            func swing(_ u: Double) -> Double {
                let turn: Double = u * (10 + k * 2.6) * density + time * (3.2 + k * 0.7) + k * 1.3
                return shape(u) * sin(turn)
            }
            var path = Path()
            let steps = steps ?? Int(min(110, max(40, width / 2)))
            for step in 0...steps {
                let u = Double(step) / Double(steps)
                let point = CGPoint(x: left + width * u, y: centre + swing(u) * height)
                step == 0 ? path.move(to: point) : path.addLine(to: point)
            }
            // The line glows along its length, most where it swings highest.
            let glowing = shading((0...60).map { step in
                let u = Double(step) / 60
                let heat = pow(sin(.pi * u), 2) * (0.25 + 0.75 * pow(swing(u), 2))
                return Gradient.Stop(color: color.opacity(heat * (light?(u) ?? 1)), location: u)
            })
            // Many faint layers, each a little wider, so the light falls away with no edge to see.
            let share = 0.13 * 11 / Double(rings) * strength * (isOnLight ? 0.5 : 1)
            for ring in 1...rings {
                let reach = Double(ring) * 12 / Double(rings + 1)
                context.opacity = share * pow(1 - reach / 12, 1.6)
                context.stroke(path, with: glowing, lineWidth: lineWidth + reach * reach * 0.15 * glow)
            }
            context.opacity = 0.9 * strength
            context.stroke(path, with: line(in: color), lineWidth: lineWidth)
        }
    }

    private func line(in color: Color) -> GraphicsContext.Shading {
        guard let light else {
            return shading([
                Gradient.Stop(color: color.opacity(0), location: 0), Gradient.Stop(color: color, location: 0.5),
                Gradient.Stop(color: color.opacity(0), location: 1),
            ])
        }
        return shading((0...60).map { step in
            let u = Double(step) / 60
            let edges = min(1, u * 14, (1 - u) * 14)
            return Gradient.Stop(color: color.opacity(min(1, max(0, light(u))) * edges), location: u)
        })
    }

    private func shading(_ stops: [Gradient.Stop]) -> GraphicsContext.Shading {
        .linearGradient(
            Gradient(stops: stops), startPoint: CGPoint(x: left, y: 0), endPoint: CGPoint(x: left + width, y: 0))
    }

    private var colors: [Color] {
        if isMuted { return isOnLight ? Theme.waveMutedOnLight : Theme.waveMutedOnDark }
        return isOnLight ? Theme.waveOnLight : Theme.Notch.ripple
    }
}
