import SwiftUI

/// First launch: pick a language and download a speech model.
struct WelcomeView: View {
    let store: ModelStore
    @State private var picked: SpeechModel?

    private var selection: SpeechModel { picked ?? store.suggested }
    private var download: ModelDownload? { store.downloads[selection] }

    private var place: String {
        selection.isOnline ? "Groq gets each recording and sends back the words." : "Everything runs on this \(Device.name)."
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Welcome to Dito")
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(Theme.text)
                .accessibilityAddTraits(.isHeader)
            Text("\(place) You can change this later in Settings.")
                .font(.system(size: 15))
                .foregroundStyle(Theme.secondaryText)
                .padding(.top, 8)
            HStack {
                Text("Preferred language").font(.system(size: 14, weight: .medium)).foregroundStyle(Theme.text)
                Spacer()
                LanguagePicker(selection: store.language) { language in
                    store.choose(language)
                    picked = nil
                }
            }
            .padding(.top, 22)
            VStack(spacing: 8) {
                ForEach(choices) { model in
                    ModelChoice(model: model, isSuggested: model == store.suggested, isSelected: model == selection) {
                        picked = model
                    }
                }
            }
            .padding(.top, 18)
            if let error = store.errorMessage { Notice(text: error).padding(.top, 12) }
            if selection.isOnline {
                GroqKeyForm(store: store, model: selection, action: "Check and continue").padding(.top, 22)
            } else {
                Button(download?.title ?? "Download and continue") {
                    Task { await store.download(selection) }
                }
                .buttonStyle(PrimaryButtonStyle())
                .monospacedDigit()
                .padding(.top, 22)
            }
            if let download { DownloadStatus(download: download, size: selection.downloadSize).padding(.top, 14).transition(.opacity) }
        }
        .animation(.smooth(duration: 0.35), value: download != nil)
        .disabled(download != nil)
        .padding(32)
        .frame(maxWidth: 560)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// The suggested model first, then the others that know the language.
    private var choices: [SpeechModel] {
        let usable = store.available.filter { $0.understands(store.language) }
        return usable.filter { $0 == store.suggested } + usable.filter { $0 != store.suggested }
    }
}

private struct DownloadStatus: View {
    let download: ModelDownload
    let size: String

    var body: some View {
        VStack(spacing: 8) {
            ThinProgressBar(fraction: download.fraction, isBusy: download == .preparing)
            Text(download == .preparing ? "Setting it up for this \(Device.name). This takes a few seconds." : size)
                .font(.system(size: 13))
                .foregroundStyle(Theme.secondaryText)
        }
    }
}

private struct ModelChoice: View {
    let model: SpeechModel
    let isSuggested: Bool
    let isSelected: Bool
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 14) {
                Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                    .font(.system(size: 16))
                    .foregroundStyle(isSelected ? Theme.text : Theme.secondaryText)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 8) {
                        Text(model.title).font(.system(size: 14, weight: .medium)).foregroundStyle(Theme.text)
                        if isSuggested { Tag(title: "Suggested") }
                    }
                    Text(model.summary).font(.system(size: 13)).foregroundStyle(Theme.secondaryText)
                }
                Spacer()
                Text(model.downloadSize).font(.system(size: 13)).foregroundStyle(Theme.secondaryText)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(isSelected ? Theme.text : Theme.rule) }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
