#if os(macOS)
import SwiftUI

/// The wave at the top of the window. Click it to talk, and the words land in your history below.
struct WindowWave: View {
    let store: DictationStore
    let shortcut: Shortcut

    var body: some View {
        ZStack(alignment: .bottom) {
            Button(action: toggle) {
                LivingWave(isRecording: store.phase.isRecording) { store.level }.contentShape(.rect)
            }
            .buttonStyle(.plain)
            .disabled(isBusy)
            .accessibilityLabel(isTalking ? "Finish talking" : "Talk")
            caption
                .font(.system(size: 14))
                .foregroundStyle(Theme.secondaryText)
                .padding(.horizontal, 22)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .allowsHitTesting(isTalking)
        }
        .frame(height: 176)
        .animation(.smooth(duration: 0.3), value: store.phase)
        // Never keep listening where you can't see it.
        .onDisappear { if isTalking { Task { await store.finish() } } }
    }

    private var isTalking: Bool { store.isInWindow && store.phase.isActive }
    /// The notch is listening, or the last words are still being worked out.
    private var isBusy: Bool { store.phase != .idle && !isTalking }

    private func toggle() {
        let isTalking = isTalking
        Task {
            if isTalking { await store.finish() } else { await store.start(inWindow: true) }
        }
    }

    @ViewBuilder private var caption: some View {
        switch store.phase {
        case .waking where store.isInWindow, .listening where store.isInWindow, .finishing where store.isInWindow:
            HStack(spacing: 12) {
                IconButton(title: "Cancel", systemImage: "xmark") { store.cancel() }
                Text(store.transcript.isEmpty ? "Listening" : store.transcript)
                    .foregroundStyle(store.transcript.isEmpty ? Theme.secondaryText : Theme.text)
                    .lineLimit(2)
                    .truncationMode(.head)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                DoneButton(isFinishing: store.phase == .finishing) { Task { await store.finish() } }
            }
            .transition(.opacity)
        case .finished(let message) where store.isInWindow, .failed(let message) where store.isInWindow:
            Text(message).foregroundStyle(Theme.text).transition(.opacity)
        default:
            HStack(spacing: 8) {
                Text("Click, or press")
                KeyCaps(shortcut: shortcut)
                Text("and talk")
            }
            .transition(.opacity)
        }
    }
}

/// Barely moves at rest, and stops while you use another app, so an open window costs no battery.
private struct LivingWave: View {
    let isRecording: Bool
    let level: () -> Float
    @State private var motion = WaveMotion()
    @State private var isAsleep = false
    @Environment(\.controlActiveState) private var activity
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var isMotionReduced

    var body: some View {
        let isResting = activity == .inactive && !isRecording
        TimelineView(.animation(minimumInterval: isRecording ? nil : 1 / 30, paused: isAsleep || isMotionReduced)) { timeline in
            Canvas { context, size in
                if !isMotionReduced {
                    motion.advance(
                        to: timeline.date.timeIntervalSinceReferenceDate, isActive: true, level: Double(level()),
                        pace: min(1, 0.3 + motion.loudness))
                }
                let presence = isMotionReduced ? 1 : motion.presence
                let width = (size.width + 40) * (0.12 + 0.88 * presence)
                WaveThreads(
                    left: (size.width - width) / 2, width: width, centre: 74,
                    height: (isMotionReduced ? 0.4 : motion.loudness) * 48, strength: min(1, presence),
                    isOnLight: scheme == .light
                ).draw(in: &context, time: isMotionReduced ? 1 : motion.time)
            }
        }
        .task(id: isResting) {
            if isResting {
                try? await Task.sleep(for: .seconds(2))
                if !Task.isCancelled { isAsleep = true }
            } else {
                isAsleep = false
            }
        }
        .accessibilityHidden(true)
    }
}
#endif
