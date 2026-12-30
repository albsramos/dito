import SwiftUI

/// Where notes slide under the day's line: they blur and fade instead of being cut off.
enum ScrollEdge {
    static let height = 40.0

    /// From 0 with the list at the top to 1 once it has scrolled a little, so the first note is never blurred at rest.
    static func strength(contentTop: Double) -> Double { min(1, max(0, -contentTop / 24)) }

    /// A tall piece starts to blur when its last lines get near the edge, not its first.
    static func blur(top: Double, bottom: Double, strength: Double) -> Double {
        let middle = bottom - min(bottom - top, height) / 2
        return 7 * strength * min(1, max(0, 1 - middle / height))
    }
}

extension View {
    func blursAtScrollEdge(_ strength: Double) -> some View {
        visualEffect { content, geometry in
            let frame = geometry.frame(in: .scrollView)
            return content.blur(radius: ScrollEdge.blur(top: frame.minY, bottom: frame.maxY, strength: strength))
        }
    }

    func fadesAtScrollEdge(_ strength: Double) -> some View {
        mask {
            VStack(spacing: 0) {
                LinearGradient(colors: [.black.opacity(1 - strength), .black], startPoint: .top, endPoint: .bottom)
                    .frame(height: ScrollEdge.height)
                Color.black
            }
        }
    }
}
