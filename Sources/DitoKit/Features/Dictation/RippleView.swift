import SwiftUI

/// Threads of light that move with your voice.
/// They sit on the notch's lower edge at first and settle below the camera as it opens.
struct RippleView: View {
    let notchHeight: CGFloat
    let isActive: Bool
    let level: () -> Float

    @State private var motion = WaveMotion()
    /// Stays on a moment longer than the wave, so it can fade out.
    @State private var isMoving = false
    @Environment(\.accessibilityReduceMotion) private var isMotionReduced

    var body: some View {
        TimelineView(.animation(paused: !isActive && !isMoving)) { timeline in
            Canvas { context, size in
                if isMotionReduced {
                    draw(in: &context, size: size, presence: isActive ? 1 : 0, loudness: 0.5, time: 1)
                } else {
                    motion.advance(
                        to: timeline.date.timeIntervalSinceReferenceDate, isActive: isActive, level: Double(level()))
                    draw(
                        in: &context, size: size, presence: motion.presence, loudness: motion.loudness, time: motion.time)
                }
            }
        }
        .task(id: isActive) {
            if isActive {
                isMoving = true
            } else {
                try? await Task.sleep(for: .seconds(1.5))
                if !Task.isCancelled { isMoving = false }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func draw(in context: inout GraphicsContext, size: CGSize, presence: Double, loudness: Double, time: Double) {
        guard presence > 0.004, size.width > 40 else { return }
        let centre = min(size.height - 7, notchHeight + 36)
        let room = min(1, max(0.06, (size.height - notchHeight - 6) / 90))
        // Unrolls from the middle.
        let width = (size.width - 16) * (0.12 + 0.88 * presence)
        let left = (size.width - width) / 2
        WaveThreads(left: left, width: width, centre: centre, height: loudness * room * 31, strength: min(1, presence))
            .draw(in: &context, time: time)
    }
}
