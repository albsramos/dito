import SwiftUI

/// A hairline that fills up. While busy it stays full and a glint runs along it, so it never looks stuck.
struct ThinProgressBar: View {
    let fraction: Double
    let isBusy: Bool
    @Environment(\.accessibilityReduceMotion) private var isMotionReduced

    private let glintWidth = 120.0

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Theme.rule
                Theme.text
                    .frame(width: proxy.size.width * fraction)
                    .animation(.smooth(duration: 0.4), value: fraction)
                if isBusy, !isMotionReduced { glint(across: proxy.size.width) }
            }
        }
        .frame(height: 3)
        .clipShape(.capsule)
        .accessibilityElement()
        .accessibilityLabel("Download progress")
        .accessibilityValue(isBusy ? "Getting it ready" : "\(Int(fraction * 100))%")
    }

    private func glint(across width: Double) -> some View {
        TimelineView(.animation) { timeline in
            let lap = 1.4
            let progress = timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: lap) / lap
            LinearGradient(
                colors: [Theme.background.opacity(0), Theme.background.opacity(0.85), Theme.background.opacity(0)],
                startPoint: .leading, endPoint: .trailing
            )
            .frame(width: glintWidth)
            .offset(x: progress * (width + glintWidth) - glintWidth)
        }
    }
}
