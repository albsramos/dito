import SwiftUI

struct NotchView: View {
    let store: DictationStore
    let layout: NotchLayout
    @Environment(\.accessibilityReduceMotion) private var isMotionReduced

    var body: some View {
        let size = layout.size(for: store.phase)
        ZStack(alignment: .top) {
            Color.black
            RippleView(notchHeight: layout.notch.height, isActive: store.phase.isRecording) { store.level }
            content
        }
        .frame(width: size.width, height: size.height)
        .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: radius, bottomTrailingRadius: radius))
        .shadow(color: .black.opacity(store.phase == .idle ? 0 : 0.35), radius: 16, y: 6)
        .contentShape(.rect)
        .onTapGesture { if store.phase == .idle { Task { await store.start() } } }
        .animation(isMotionReduced ? nil : .timingCurve(0.22, 1, 0.36, 1, duration: 0.62), value: store.phase)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .environment(\.colorScheme, .dark)
    }

    private var radius: CGFloat { store.phase == .idle ? 10 : 26 }

    @ViewBuilder private var content: some View {
        switch store.phase {
        case .idle, .waking:
            EmptyView()
        case .listening, .finishing:
            NotchTranscript(store: store)
                .padding(.top, layout.notch.height + 70)
                .frame(width: 560, height: layout.notch.height + 186)
                .transition(.asymmetric(insertion: .opacity.animation(.easeOut(duration: 0.35).delay(0.28)), removal: .opacity.animation(.easeOut(duration: 0.12))))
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
}

/// The live words, the mode buttons and Done.
private struct NotchTranscript: View {
    let store: DictationStore

    var body: some View {
        VStack(spacing: 0) {
            Text(store.transcript.isEmpty ? store.mode.hint : store.transcript)
                .font(.system(size: 17))
                .lineSpacing(3)
                .multilineTextAlignment(.center)
                .foregroundStyle(store.transcript.isEmpty ? Theme.Notch.secondaryText : Theme.Notch.text)
                // Cut from the start, so the newest words always show.
                .lineLimit(2)
                .truncationMode(.head)
                .frame(maxWidth: .infinity, minHeight: 50, maxHeight: 50)
                .accessibilityAddTraits(.updatesFrequently)
            Spacer(minLength: 8)
            HStack(spacing: 4) {
                ForEach(DictationMode.allCases, id: \.self) { mode in
                    NotchModeButton(mode: mode, isSelected: store.mode == mode) { store.mode = mode }
                }
                Spacer()
                NotchDoneButton(isFinishing: store.phase == .finishing) { Task { await store.finish() } }
            }
        }
        .padding(.horizontal, 22)
        .padding(.bottom, 16)
    }
}

private struct NotchModeButton: View {
    let mode: DictationMode
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(mode.title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Theme.Notch.text)
                .padding(.horizontal, 14)
                .frame(height: 32)
                .background(isSelected ? Theme.Notch.selected : .clear, in: .capsule)
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct NotchDoneButton: View {
    let isFinishing: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(isFinishing ? "Finishing" : "Done")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 18)
                .frame(height: 32)
                .background(Theme.accent.opacity(isFinishing ? 0.6 : 1), in: .capsule)
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .disabled(isFinishing)
    }
}
