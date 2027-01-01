#if os(macOS)
import SwiftUI

/// The models that run on this Mac. Clicking one you have switches at once.
struct LocalModelList: View {
    let store: ModelStore

    /// The ones you have, then the one that suits your language, then the rest.
    private var models: [SpeechModel] {
        func rank(_ model: SpeechModel) -> Int {
            if store.installed.contains(model) { return 0 }
            if model == store.suggested { return 1 }
            return model.understands(store.language) ? 2 : 3
        }
        return store.available.enumerated().sorted { (rank($0.element), $0.offset) < (rank($1.element), $1.offset) }.map(\.element)
    }

    var body: some View {
        VStack(spacing: 0) {
            ForEach(models) { model in
                if model != models.first { Theme.rule.frame(height: 1) }
                LocalModelRow(store: store, model: model)
            }
        }
    }
}

private struct LocalModelRow: View {
    let store: ModelStore
    let model: SpeechModel

    private var isInstalled: Bool { store.installed.contains(model) }
    private var isUsed: Bool { store.defaultModel == .local(model) }

    var body: some View {
        ChoiceRow(isUsed: isUsed, isEnabled: isInstalled, onSelect: { store.use(.local(model)) }) {
            VStack(alignment: .leading, spacing: 2) {
                Text(model.title).font(.system(size: 14, weight: .medium)).foregroundStyle(Theme.text)
                Text("\(model.summary) · \(model.coverage)")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.secondaryText)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                if let download = store.downloads[model] { progress(download).padding(.top, 6) }
            }
        } side: {
            side
        }
    }

    private func progress(_ download: ModelDownload) -> some View {
        HStack(spacing: 12) {
            ThinProgressBar(fraction: download.fraction, isBusy: download == .preparing)
            Text(download == .preparing ? "Getting it ready" : "\(Int(download.fraction * Double(model.megabytes))) of \(model.megabytes) MB")
                .font(.system(size: 12).monospacedDigit())
                .foregroundStyle(Theme.secondaryText)
                .fixedSize()
        }
    }

    @ViewBuilder private var side: some View {
        if let download = store.downloads[model] {
            if case .downloading = download { IconButton(title: "Cancel the download", systemImage: "xmark") { store.cancelDownload(model) } }
        } else if isUsed {
            Text("In use").font(.system(size: 13)).foregroundStyle(Theme.secondaryText)
        } else if isInstalled {
            IconButton(title: "Remove from this Mac", systemImage: "trash") { store.remove(model) }
        } else {
            Text("\(model.megabytes) MB").font(.system(size: 13)).foregroundStyle(Theme.secondaryText).fixedSize()
            Button("Download") { Task { await store.download(model) } }
                .buttonStyle(OutlineButtonStyle())
                .accessibilityLabel("Download \(model.title), \(model.downloadSize)")
        }
    }
}

/// A line in a list of models: a tick if it's in use, and the whole line can be clicked if it can be used.
struct ChoiceRow<Details: View, Side: View>: View {
    let isUsed: Bool
    let isEnabled: Bool
    let onSelect: () -> Void
    @ViewBuilder let details: Details
    @ViewBuilder let side: Side
    @State private var isHovered = false

    var body: some View {
        HStack(spacing: 10) {
            Button(action: onSelect) {
                HStack(spacing: 10) {
                    Image(systemName: "checkmark")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Theme.text)
                        .opacity(isUsed ? 1 : 0)
                        .frame(width: 16)
                        .accessibilityHidden(true)
                    details
                    Spacer(minLength: 0)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            // Not `.disabled`, which would make the words fainter.
            .allowsHitTesting(isEnabled)
            .accessibilityAddTraits(isUsed ? .isSelected : [])
            side
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(minHeight: 52)
        .background(isUsed || (isHovered && isEnabled) ? Theme.hover : .clear)
        .onHover { isHovered = $0 }
    }
}
#endif
