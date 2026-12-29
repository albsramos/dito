#if os(iOS)
import SwiftUI

/// The row under your thumb: Talk, which slides over and becomes Done while Cancel and Pause drip out of it.
struct PhoneControls: View {
    static let height = ButtonFlow.height

    let store: DictationStore
    /// How far Talk has turned into the other three, from 0 to 1.
    @State private var progress = 0.0
    @Environment(\.accessibilityReduceMotion) private var isMotionReduced

    var body: some View {
        GeometryReader { proxy in
            let width = min(Double(proxy.size.width) - 40, 420)
            PhoneButtons(store: store, isOpen: isOpen, width: width, progress: progress)
                .frame(width: width, height: Self.height)
                .frame(maxWidth: .infinity)
        }
        .frame(height: Self.height)
        .environment(\.colorScheme, .dark)
        .onChange(of: isOpen, initial: true) {
            // The curves are in `ButtonFlow`, so time itself runs evenly.
            withAnimation(isMotionReduced ? nil : .linear(duration: isOpen ? 1 : 0.7)) { progress = isOpen ? 1 : 0 }
        }
    }

    private var isOpen: Bool { store.phase.isActive || store.phase == .finishing }
}

private struct PhoneButtons: View, Animatable {
    let store: DictationStore
    let isOpen: Bool
    let width: Double
    var progress: Double

    nonisolated var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        let flow = ButtonFlow(progress: progress, width: width)
        ZStack(alignment: .topLeading) {
            ButtonLiquid(flow: flow, progress: progress)
            icon("Cancel", "xmark", at: flow.cancel) { store.cancel() }
            icon(isPaused ? "Resume" : "Pause", isPaused ? "play.fill" : "pause.fill", at: flow.pause) {
                isPaused ? store.resume() : store.pause()
            }
            .disabled(isFinishing)
            main(flow)
        }
    }

    private var isPaused: Bool { store.phase == .paused }
    private var isFinishing: Bool { store.phase == .finishing }

    private func main(_ flow: ButtonFlow) -> some View {
        Button {
            Task { isOpen ? await store.finish() : await store.start() }
        } label: {
            ZStack {
                Label("Talk", systemImage: "waveform").opacity(flow.talkOpacity)
                Text(isFinishing ? "Finishing" : "Done").opacity(flow.doneOpacity * (isFinishing ? 0.6 : 1))
            }
            .font(.system(size: 17, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: flow.main.width, height: flow.main.height)
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .disabled(isFinishing)
        .accessibilityLabel(isOpen ? (isFinishing ? "Finishing" : "Done") : "Talk")
        .offset(x: flow.main.minX)
    }

    private func icon(
        _ title: String, _ systemImage: String, at drop: ButtonFlow.Drop, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 18, weight: .semibold))
                .contentTransition(.symbolEffect(.replace))
                .foregroundStyle(Theme.Notch.text)
                .frame(width: ButtonFlow.height, height: ButtonFlow.height)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .scaleEffect(0.4 + 0.6 * drop.iconOpacity)
        .opacity(drop.iconOpacity)
        .offset(x: drop.center.x - ButtonFlow.height / 2, y: drop.center.y - ButtonFlow.height / 2)
        .allowsHitTesting(isOpen)
        .accessibilityHidden(!isOpen)
    }
}
#endif
