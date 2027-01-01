import SwiftUI

/// The live words, Pause, Copy and Done.
struct NotchTranscript: View {
    let store: DictationStore

    var body: some View {
        VStack(spacing: 0) {
            words.frame(height: 120)
            Spacer(minLength: 8)
            if store.helper != nil, store.phase != .paused { helped } else { buttons }
        }
        .padding(.horizontal, 22)
        .padding(.bottom, 16)
    }

    private var buttons: some View {
        HStack(spacing: 4) {
            pauseButton
            if store.phase == .paused, !store.transcript.isEmpty {
                NotchCopyButton { store.copy() }
                    .transition(.opacity.combined(with: .scale(scale: 0.8)))
            }
            if let helper = store.helper { HelperPill(text: "\(helper.title) · stays on this \(Device.name)") }
            Spacer()
            AccentPill(title: store.doneTitle, isBusy: store.phase == .finishing) { Task { await store.finish() } }
        }
    }

    /// A model on this Mac has taken over from a provider.
    private var helped: some View {
        HStack {
            let name = store.helper?.title ?? ""
            if store.phase == .finishing {
                HelperPill(text: "\(name) · stays on this \(Device.name)")
                Spacer()
                if let provider = store.provider {
                    NotchTextButton(title: "Try \(provider.name) again") { Task { await store.retryOnline() } }
                }
            } else {
                // Dito couldn't type it, and that matters more.
                let isCopied = store.phase == .finished(message: Device.copiedMessage)
                HelperPill(text: isCopied ? Device.copiedMessage : "Transcribed on this \(Device.name) with \(name)")
                Spacer()
                AccentPill(title: "Copy", isBusy: false) { store.copy() }
            }
        }
    }

    @ViewBuilder private var words: some View {
        if store.problem != nil, store.helper != nil {
            (Text("\(store.problem ?? ""). ").foregroundStyle(Theme.Notch.secondaryText)
                + Text(DictationStore.finishingHere).foregroundStyle(Theme.Notch.text))
                .font(.system(size: 17))
                .frame(height: 50)
                .frame(maxHeight: .infinity, alignment: .bottom)
        } else if store.problem != nil || store.transcript.isEmpty {
            Text(store.problem ?? (store.phase == .paused ? "Paused" : "Listening"))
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

/// The last two lines are always clear. Older ones roll up, blur and fade out before they reach the light.
private struct RollingWords: View {
    let text: String
    @Environment(\.accessibilityReduceMotion) private var isMotionReduced

    var body: some View {
        ZStack {
            words.clipped().blur(radius: 3).mask { fade(from: 0.66, to: 0.56) }.accessibilityHidden(true)
            words.mask { fade(from: 0.54, to: 0.64) }.accessibilityAddTraits(.updatesFrequently)
        }
        .mask {
            LinearGradient(
                stops: [
                    .init(color: .clear, location: 0.3),
                    .init(color: .black.opacity(0.07), location: 0.44),
                    .init(color: .black.opacity(0.4), location: 0.58),
                    .init(color: .black, location: 0.64),
                ],
                startPoint: .top, endPoint: .bottom)
        }
    }

    private var words: some View {
        Text(text)
            .font(.system(size: 17))
            .lineSpacing(3)
            .multilineTextAlignment(.center)
            .foregroundStyle(Theme.Notch.text)
            // Swap the words at once. Fading between versions leaves ghosts of the old ones.
            .contentTransition(.identity)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity)
            .padding(.bottom, 4)
            .frame(height: 120, alignment: .bottom)
            .animation(isMotionReduced ? nil : .easeOut(duration: 0.3), value: text)
    }

    /// Clear at `from`, solid at `to`.
    private func fade(from: Double, to: Double) -> LinearGradient {
        LinearGradient(
            colors: [.clear, .black], startPoint: UnitPoint(x: 0.5, y: from), endPoint: UnitPoint(x: 0.5, y: to))
    }
}

/// Says that a model on this Mac did the work.
private struct HelperPill: View {
    let text: String

    var body: some View {
        Label(text, systemImage: text == Device.copiedMessage ? "doc.on.clipboard" : "lock.fill")
            .font(.system(size: 12))
            .foregroundStyle(Theme.Notch.secondaryText)
            .lineLimit(1)
            .padding(.horizontal, 11)
            .frame(height: 26)
            .background(Theme.Notch.selected.opacity(0.6), in: .capsule)
    }
}

private struct NotchTextButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Theme.Notch.text)
                .fixedSize()
                .padding(.horizontal, 18)
                .frame(height: 32)
                .background(Theme.Notch.selected, in: .capsule)
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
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
        NotchIconButton(title: isCopied ? "Copied" : "Copy", systemImage: isCopied ? "checkmark" : "square.fill.on.square.fill") {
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
