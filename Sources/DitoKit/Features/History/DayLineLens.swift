import SwiftUI

/// The frosted glass over a selected stretch of the day line: hairline, grab notches, and the two time chips.
struct DayLineLens: View {
    let range: DayRange
    let shape: DayShape
    let startLabel: String
    let endLabel: String
    let inset: Double
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var isTransparencyReduced

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width, height = geo.size.height
            let start = x(of: range.start, width: width), end = x(of: range.end, width: width)
            let lensHeight = min(height - 26, max(68, height * 0.70))
            let top = (height - lensHeight) / 2 + 6
            ZStack(alignment: .topLeading) {
                glass
                    .frame(width: max(8, end - start), height: lensHeight)
                    .offset(x: start, y: top)
                notch.position(x: start, y: top + lensHeight / 2)
                notch.position(x: end, y: top + lensHeight / 2)
                chip(startLabel).position(x: chipX(start, width: width, label: startLabel), y: top)
                chip(endLabel).position(x: chipX(end, width: width, label: endLabel), y: top)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var glass: some View {
        let radius = 14.0
        return RoundedRectangle(cornerRadius: radius, style: .continuous)
            .fill(fill)
            .background {
                if !isTransparencyReduced {
                    // Keep the frost light enough that the colour waves stay readable through it.
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .fill(.ultraThinMaterial)
                        .opacity(scheme == .light ? 0.35 : 0.22)
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(scheme == .light ? Theme.Lens.hairlineOnLight : Theme.Lens.hairline, lineWidth: 1)
            }
            .shadow(color: Theme.Lens.shadow, radius: 18, y: 8)
    }

    private var fill: Color {
        if isTransparencyReduced { return scheme == .light ? Theme.Lens.fillOnLight : Theme.raised.opacity(0.28) }
        return scheme == .light ? Color.white.opacity(0.22) : Theme.Lens.fill
    }

    private var notch: some View {
        Capsule()
            .fill(scheme == .light ? Theme.Lens.notchOnLight : Theme.Lens.notch)
            .frame(width: 2, height: 18)
    }

    private func chip(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .medium, design: .monospaced))
            .foregroundStyle(Theme.text)
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background(Theme.Lens.chip.opacity(0.92), in: .rect(cornerRadius: 5, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .strokeBorder(scheme == .light ? Theme.Lens.hairlineOnLight : Theme.Lens.hairline, lineWidth: 1)
            }
    }

    private func x(of hour: Double, width: Double) -> Double {
        inset + shape.place(of: hour) * max(0, width - inset * 2)
    }

    /// Keeps a chip on the line when the range sits against an edge.
    private func chipX(_ edge: Double, width: Double, label: String) -> Double {
        let half = Double(label.count) * 3.6 + 10
        return min(max(edge, half + 4), width - half - 4)
    }
}
