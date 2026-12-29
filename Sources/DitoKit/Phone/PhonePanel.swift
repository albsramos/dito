#if os(iOS)
import SwiftUI

/// The notch of the iPhone: black glass that grows out of the Dynamic Island while you talk.
struct PhonePanel: View {
    let store: DictationStore
    @Environment(\.accessibilityReduceMotion) private var isMotionReduced

    var body: some View {
        GeometryReader { proxy in
            let top = proxy.safeAreaInsets.top
            let shape = PhonePanelShape(phase: store.phase, screen: proxy.size.width, top: top)
            ZStack(alignment: .top) {
                Color.black
                    .opacity(isTalking ? 0.45 : 0)
                    .contentShape(.rect)
                    .allowsHitTesting(store.phase != .idle)
                    .accessibilityHidden(true)
                ZStack(alignment: .top) {
                    Color.black
                    RippleView(notchHeight: max(0, top - shape.y), isActive: store.phase.isRecording) { store.level }
                    content(shape)
                }
                .frame(width: shape.size.width, height: shape.size.height)
                .clipShape(.rect(cornerRadius: shape.radius, style: .continuous))
                .offset(y: shape.y)
                .opacity(store.phase == .idle ? 0 : 1)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .ignoresSafeArea()
        }
        .animation(isMotionReduced ? .easeOut(duration: 0.2) : .spring(duration: 0.55, bounce: 0.16), value: store.phase)
        .environment(\.colorScheme, .dark)
        .sensoryFeedback(.impact, trigger: store.phase.isRecording)
    }

    private var isTalking: Bool { store.phase.isActive || store.phase == .finishing }

    @ViewBuilder private func content(_ shape: PhonePanelShape) -> some View {
        switch store.phase {
        case .idle, .waking:
            EmptyView()
        case .listening, .paused, .finishing:
            PhoneTranscript(store: store)
                .padding(EdgeInsets(top: shape.top - shape.y + 76, leading: 20, bottom: 20, trailing: 20))
                .frame(width: shape.size.width, height: shape.size.height)
                .transition(.opacity)
        case .finished(let message), .failed(let message):
            Text(message)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Theme.Notch.text)
                .frame(height: shape.size.height - (shape.top - shape.y) - 8)
                .padding(.top, shape.top - shape.y)
                .fixedSize()
                .transition(.opacity)
        }
    }
}

/// Where the black panel is at each step.
struct PhonePanelShape: Equatable {
    /// The bottom of the Dynamic Island's area, in points from the top of the screen.
    let top: CGFloat
    let y: CGFloat
    let size: CGSize
    let radius: CGFloat

    init(phase: DictationPhase, screen: CGFloat, top: CGFloat) {
        self.top = top
        let edge = 8.0
        switch phase {
        case .idle:
            (y, size, radius) = (14, CGSize(width: 122, height: 36), 18)
        case .waking:
            (y, size, radius) = (edge, CGSize(width: 220, height: top + 30), 40)
        case .listening, .paused, .finishing:
            (y, size, radius) = (edge, CGSize(width: screen - edge * 2, height: top + 300), 48)
        case .finished, .failed:
            (y, size, radius) = (edge, CGSize(width: min(screen - edge * 2, 300), height: top + 36), 40)
        }
    }
}

/// The live words, Cancel, Pause and Done.
private struct PhoneTranscript: View {
    let store: DictationStore

    var body: some View {
        VStack(spacing: 16) {
            words.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            HStack(spacing: 10) {
                iconButton("Cancel", "xmark") { store.cancel() }
                iconButton(isPaused ? "Resume" : "Pause", isPaused ? "play.fill" : "pause.fill") {
                    isPaused ? store.resume() : store.pause()
                }
                .disabled(isFinishing)
                Spacer()
                Button {
                    Task { await store.finish() }
                } label: {
                    Text(isFinishing ? "Finishing" : "Done")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 28)
                        .frame(height: 48)
                        .background(Theme.accent.opacity(isFinishing ? 0.6 : 1), in: .capsule)
                        .contentShape(.capsule)
                }
                .buttonStyle(.plain)
                .disabled(isFinishing)
            }
        }
    }

    private var isPaused: Bool { store.phase == .paused }
    private var isFinishing: Bool { store.phase == .finishing }

    @ViewBuilder private var words: some View {
        if store.transcript.isEmpty {
            Text(isPaused ? "Paused" : "Listening").font(.system(size: 19)).foregroundStyle(Theme.Notch.secondaryText)
        } else {
            // The newest words stay at the bottom. Older ones fade out before they reach the light.
            Color.clear
                .overlay(alignment: .bottom) {
                    Text(store.transcript)
                        .font(.system(size: 19))
                        .lineSpacing(4)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(Theme.Notch.text)
                        .contentTransition(.identity)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity)
                }
                .mask {
                    LinearGradient(
                        stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.45)],
                        startPoint: .top, endPoint: .bottom)
                }
                .accessibilityAddTraits(.updatesFrequently)
        }
    }

    private func iconButton(_ title: String, _ systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 17, weight: .semibold))
                .contentTransition(.symbolEffect(.replace))
                .foregroundStyle(Theme.Notch.text)
                .frame(width: 48, height: 48)
                .background(Theme.Notch.selected, in: .circle)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }
}
#endif
