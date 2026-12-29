import SwiftUI

/// Dito's light as bars. Live Activities can't draw every frame, but iOS does slide bars from one height to the next.
struct Wave: View {
    let heights: [Double]
    let bars: Int
    let height: Double
    let barWidth: Double
    let spacing: Double

    var body: some View {
        HStack(spacing: spacing) {
            ForEach(0..<bars, id: \.self) { bar in
                Capsule()
                    .fill(color(of: bar))
                    .frame(width: barWidth, height: max(barWidth, height * value(of: bar)))
                    .shadow(color: color(of: bar).opacity(0.7), radius: 3)
            }
        }
        .frame(height: height)
        .animation(.smooth(duration: 0.5), value: heights)
        .accessibilityHidden(true)
    }

    private func value(of bar: Int) -> Double {
        guard !heights.isEmpty else { return 0 }
        return heights[min(heights.count - 1, bar * heights.count / bars + heights.count / bars / 2)]
    }

    /// Runs through the colours of the light from one end to the other.
    private func color(of bar: Int) -> Color {
        let colors = Theme.Notch.ripple
        let place = Double(bar) / Double(max(1, bars - 1)) * Double(colors.count - 1)
        let index = min(colors.count - 2, Int(place))
        return colors[index].mix(with: colors[index + 1], by: place - Double(index))
    }
}
