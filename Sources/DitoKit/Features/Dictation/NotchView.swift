import SwiftUI

struct NotchView: View {
    let store: DictationStore
    let layout: NotchLayout
    @Environment(\.accessibilityReduceMotion) private var isMotionReduced

    var body: some View {
        let size = layout.size(for: phase, isOpen: isHelped)
        ZStack(alignment: .top) {
            Color.black
            RippleView(notchHeight: layout.notch.height, isActive: phase.isRecording) { store.level }
            content
        }
        .frame(width: size.width, height: size.height)
        .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: radius, bottomTrailingRadius: radius))
        .shadow(color: .black.opacity(phase == .idle ? 0 : 0.35), radius: 16, y: 6)
        .contentShape(.rect)
        .onTapGesture { if store.phase == .idle { Task { await store.start() } } }
        .animation(isMotionReduced ? nil : .spring(duration: 0.55, bounce: 0), value: phase)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .environment(\.colorScheme, .dark)
    }

    /// Stays closed while you talk in the window.
    private var phase: DictationPhase { store.isInWindow ? .idle : store.phase }
    /// A model on this Mac finished for a provider, so the words stay to be read for a moment.
    private var isHelped: Bool { if case .finished = phase { store.helper != nil } else { false } }
    private var radius: CGFloat { phase == .idle ? 10 : 26 }

    @ViewBuilder private var content: some View {
        switch phase {
        case .idle, .waking:
            EmptyView()
        case .listening, .paused, .finishing:
            transcript
        case .finished where isHelped:
            transcript
        case .finished(let message), .failed(let message):
            Text(message)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Theme.Notch.text)
                .frame(height: 34)
                .padding(.top, layout.notch.height)
                .fixedSize()
                .transition(.opacity.animation(.easeOut(duration: 0.25).delay(0.15)))
        }
    }

    private var transcript: some View {
        NotchTranscript(store: store)
            .padding(.top, layout.notch.height)
            .frame(width: 560, height: layout.notch.height + 186)
            .transition(.asymmetric(insertion: .opacity.animation(.easeOut(duration: 0.35).delay(0.28)), removal: .opacity.animation(.easeOut(duration: 0.12))))
    }
}
