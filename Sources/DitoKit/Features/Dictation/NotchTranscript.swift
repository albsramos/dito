import SwiftUI

/// The live words, the mode buttons, Pause and Done.
struct NotchTranscript: View {
    let store: DictationStore

    var body: some View {
        VStack(spacing: 0) {
            words.frame(height: 120)
            Spacer(minLength: 8)
            HStack(spacing: 4) {
                ForEach(DictationMode.allCases, id: \.self) { mode in
                    NotchModeButton(mode: mode, isSelected: store.mode == mode) { store.mode = mode }
                }
                Spacer()
                if store.phase == .paused, !store.transcript.isEmpty {
                    NotchCopyButton { store.copy() }
                        .transition(.opacity.combined(with: .scale(scale: 0.8)))
                }
                pauseButton.padding(.trailing, 4)
                NotchDoneButton(isFinishing: store.phase == .finishing) { Task { await store.finish() } }
            }
        }
        .padding(.horizontal, 22)
        .padding(.bottom, 16)
    }

    @ViewBuilder private var words: some View {
        if store.transcript.isEmpty {
            Text(store.phase == .paused ? "Paused" : store.mode.hint)
                .font(.system(size: 17))
                .foregroundStyle(Theme.Notch.secondaryText)
                .frame(height: 50)
                .frame(maxHeight: .infinity, alignment: .bottom)
        } else {
            RollingWords(text: store.transcript)
        }
    }

    private var pauseButton: some View {
        let isPaused = store.phase == .paused
        return NotchIconButton(title: isPaused ? "Resume" : "Pause", systemImage: isPaused ? "play.fill" : "pause.fill") {
            isPaused ? store.resume() : store.pause()
        }
        .disabled(store.phase == .finishing)
        .opacity(store.phase == .finishing ? 0.4 : 1)
    }
}

/// The last two lines are always clear. Older ones roll up and fade out before they reach the notch.
private struct RollingWords: View {
    let text: String
    @Environment(\.accessibilityReduceMotion) private var isMotionReduced

    var body: some View {
        Text(text)
            .font(.system(size: 17))
            .lineSpacing(3)
            .multilineTextAlignment(.center)
            .foregroundStyle(Theme.Notch.text)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity)
            .padding(.bottom, 4)
            .frame(height: 120, alignment: .bottom)
            .animation(isMotionReduced ? nil : .easeOut(duration: 0.3), value: text)
            .mask { fade }
            .accessibilityAddTraits(.updatesFrequently)
    }

    private var fade: some View {
        LinearGradient(
            stops: [
                .init(color: .clear, location: 0.05),
                .init(color: .black.opacity(0.12), location: 0.3),
                .init(color: .black.opacity(0.5), location: 0.55),
                .init(color: .black, location: 0.63),
            ],
            startPoint: .top, endPoint: .bottom)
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

private struct NotchIconButton: View {
    let title: String
    let systemImage: String
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 12, weight: .semibold))
                .contentTransition(.symbolEffect(.replace))
                .foregroundStyle(isHovered ? Theme.Notch.text : Theme.Notch.secondaryText)
                .frame(width: 32, height: 32)
                .background(isHovered ? Theme.Notch.selected : .clear, in: .circle)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .help(title)
        .accessibilityLabel(title)
    }
}

/// Turns into a tick for a moment, so you know it worked.
private struct NotchCopyButton: View {
    let action: () -> Void
    @State private var copies = 0
    @State private var isCopied = false

    var body: some View {
        NotchIconButton(title: isCopied ? "Copied" : "Copy", systemImage: isCopied ? "checkmark" : "doc.on.doc") {
            action()
            copies += 1
        }
        .task(id: copies) {
            guard copies > 0 else { return }
            isCopied = true
            try? await Task.sleep(for: .milliseconds(1400))
            if !Task.isCancelled { isCopied = false }
        }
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
