import SwiftUI

/// A small drawing of how a note sounded. It moves while you point at the note.
struct NoteWave: View {
    let item: HistoryItem
    let isMoving: Bool
    @State private var clock = WaveMotion()
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var isMotionReduced

    var body: some View {
        let levels = item.voice.flatMap { $0.isEmpty ? nil : $0 } ?? VoiceShape.sketch(from: item.text)
        // Each note starts at its own moment, so no two look alike.
        let start = Double(item.text.unicodeScalars.reduce(0) { ($0 + Int($1.value)) % 60 })
        TimelineView(.animation(minimumInterval: 1 / 60, paused: !isMoving || isMotionReduced)) { timeline in
            Canvas { context, size in
                clock.advance(to: timeline.date.timeIntervalSinceReferenceDate, isActive: isMoving, level: 0)
                WaveThreads(
                    left: 1, width: size.width - 2, centre: size.height / 2, height: size.height * 0.42, lineWidth: 1.2,
                    rings: 4, glow: 0.3, density: 1.25, isOnLight: scheme == .light,
                    shape: { VoiceShape.height(at: $0, in: levels) }
                ).draw(in: &context, time: start + clock.time)
            }
        }
        .accessibilityHidden(true)
    }
}
