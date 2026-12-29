#if os(iOS)
import SwiftUI

/// The row under your thumb: Talk, which opens into Cancel, Pause and Done, and pops back when they leave.
struct PhoneControls: View {
    static let height = 56.0

    let store: DictationStore
    @Environment(\.accessibilityReduceMotion) private var isMotionReduced

    var body: some View {
        GeometryReader { proxy in
            let width = min(Double(proxy.size.width) - 40, 420)
            let doneWidth = width - (Self.height + 10) * 2
            ZStack {
                control("Cancel", x: Self.height / 2 - width / 2) {
                    store.cancel()
                } label: {
                    icon("xmark")
                }
                control(isPaused ? "Resume" : "Pause", x: Self.height * 1.5 + 10 - width / 2) {
                    isPaused ? store.resume() : store.pause()
                } label: {
                    icon(isPaused ? "play.fill" : "pause.fill")
                }
                .disabled(isFinishing)
                control("Done", x: width / 2 - doneWidth / 2) {
                    Task { await store.finish() }
                } label: {
                    pill(isFinishing ? "Finishing" : "Done", width: isOpen || isMotionReduced ? doneWidth : Self.height)
                        .opacity(isFinishing ? 0.6 : 1)
                }
                .disabled(isFinishing)
                talk
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(height: Self.height)
        .environment(\.colorScheme, .dark)
    }

    private var isOpen: Bool { store.phase.isActive || store.phase == .finishing }
    private var isPaused: Bool { store.phase == .paused }
    private var isFinishing: Bool { store.phase == .finishing }

    private var talk: some View {
        Button {
            Task { await store.start() }
        } label: {
            pill("Talk", systemImage: "waveform", width: 168)
        }
        .buttonStyle(.plain)
        .scaleEffect(isOpen && !isMotionReduced ? 0.7 : 1)
        .opacity(isOpen ? 0 : 1)
        // Waits for the others to leave, then pops up.
        .animation(isOpen ? .easeOut(duration: 0.15) : .spring(duration: 0.45, bounce: 0.45).delay(0.17), value: isOpen)
        .allowsHitTesting(!isOpen)
        .accessibilityHidden(isOpen)
    }

    /// Starts behind Talk, in the middle, and slides out to its own place.
    private func control(
        _ title: String, x: Double, action: @escaping () -> Void, @ViewBuilder label: () -> some View
    ) -> some View {
        Button(action: action, label: label)
            .buttonStyle(.plain)
            .accessibilityLabel(title)
            .scaleEffect(isOpen || isMotionReduced ? 1 : 0.4)
            .opacity(isOpen ? 1 : 0)
            .offset(x: isOpen || isMotionReduced ? x : 0)
            .animation(isOpen ? .spring(duration: 0.5, bounce: 0.25) : .easeIn(duration: 0.2), value: isOpen)
            .allowsHitTesting(isOpen)
            .accessibilityHidden(!isOpen)
    }

    private func icon(_ name: String) -> some View {
        Image(systemName: name)
            .font(.system(size: 18, weight: .semibold))
            .contentTransition(.symbolEffect(.replace))
            .foregroundStyle(Theme.Notch.text)
            .frame(width: Self.height, height: Self.height)
            .background(Theme.Notch.selected, in: .circle)
            .contentShape(.circle)
    }

    private func pill(_ title: String, systemImage: String? = nil, width: Double) -> some View {
        HStack(spacing: 8) {
            if let systemImage { Image(systemName: systemImage) }
            Text(title).lineLimit(1).fixedSize()
        }
        .font(.system(size: 17, weight: .semibold))
        .foregroundStyle(.white)
        .frame(width: width, height: Self.height)
        .background(Theme.accent, in: .capsule)
        .clipShape(.capsule)
        .contentShape(.capsule)
    }
}
#endif
