import SwiftUI

/// One speech model: download it, make it the default or remove it.
struct ModelRow: View {
    let store: ModelStore
    let model: SpeechModel

    var body: some View {
        VStack(spacing: 10) {
            details
            if let download = store.downloads[model] {
                ThinProgressBar(fraction: download.fraction, isBusy: download == .preparing).transition(.opacity)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .animation(.smooth(duration: 0.35), value: store.downloads[model] != nil)
    }

    private var details: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 8) {
                    Text(model.title).font(.system(size: 14, weight: .medium)).foregroundStyle(Theme.text)
                    if model == store.suggested { Tag(title: "Suggested") }
                }
                Text(model.summary)
                HStack(spacing: 14) {
                    Text(model.coverage)
                    Text(model.downloadSize)
                }
            }
            .font(.system(size: 13))
            .foregroundStyle(Theme.secondaryText)
            Spacer()
            action
        }
    }

    @ViewBuilder private var action: some View {
        if let download = store.downloads[model] {
            Text(download.title)
                .font(.system(size: 13).monospacedDigit())
                .foregroundStyle(Theme.secondaryText)
        } else if model == store.defaultModel {
            Label("Default", systemImage: "checkmark")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Theme.text)
        } else if store.installed.contains(model) {
            Button("Make default") { store.makeDefault(model) }.buttonStyle(OutlineButtonStyle())
            IconButton(title: "Remove from this \(Device.name)", systemImage: "trash.fill") { store.remove(model) }
        } else {
            Button("Download") { Task { await store.download(model) } }.buttonStyle(OutlineButtonStyle())
        }
    }
}
