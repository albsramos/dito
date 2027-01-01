import SwiftUI

/// A list that's as tall as its contents up to a limit, then scrolls. The edges fade where there's more to see.
struct FadingScroll<Content: View>: View {
    let maxHeight: Double
    @ViewBuilder let content: Content
    @State private var contentHeight: Double?
    /// How much is hidden above and below, from 0 to 1.
    @State private var above = 0.0
    @State private var below = 1.0

    private var height: Double { min(maxHeight, contentHeight ?? maxHeight) }

    var body: some View {
        ScrollView {
            content
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .scrollView) } action: { frame in
                    contentHeight = frame.height
                    above = min(1, max(0, -frame.minY / 24))
                    let hidden: Double = frame.maxY - min(maxHeight, frame.height)
                    below = min(1, max(0, hidden / 24))
                }
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(height: height)
        .mask {
            VStack(spacing: 0) {
                edge(above, from: .top, to: .bottom)
                Color.black
                edge(below, from: .bottom, to: .top)
            }
        }
    }

    private func edge(_ hidden: Double, from start: UnitPoint, to end: UnitPoint) -> some View {
        LinearGradient(colors: [.black.opacity(1 - hidden), .black], startPoint: start, endPoint: end).frame(height: 44)
    }
}
