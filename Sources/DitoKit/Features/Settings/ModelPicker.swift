import SwiftUI

/// Your language and speech model. One line that opens into a list that scrolls, so it works for three models or twenty.
/// Picking a model you have switches at once. The others offer a download first.
struct ModelPicker: View {
    let store: ModelStore
    @State private var isOpen: Bool
    @State private var candidate: SpeechModel?
    @State private var query = ""
    @Environment(\.accessibilityReduceMotion) private var isMotionReduced

    init(store: ModelStore, isOpen: Bool = false) {
        self.store = store
        _isOpen = State(initialValue: isOpen)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Preferred language").font(.system(size: 14, weight: .medium)).foregroundStyle(Theme.text)
                Spacer()
                LanguagePicker(selection: store.language, onSelect: store.choose)
            }
            if let notice = store.errorMessage ?? store.mismatch { Notice(text: notice).padding(.top, 12) }
            Theme.rule.frame(height: 1).padding(.vertical, 14)
            current
            if let (model, download) = store.downloads.first {
                DownloadLine(title: "\(model.title): \(download.title)", download: download).padding(.top, 12).transition(.opacity)
            }
            if isOpen { list.padding(.top, 8).transition(.opacity) }
        }
        .animation(motion, value: store.downloads.isEmpty)
    }

    private var motion: Animation? { isMotionReduced ? nil : .smooth(duration: 0.35) }

    private var current: some View {
        Button {
            // Not `.animation(_:value:)`, which would leave everything below the list to jump.
            withAnimation(motion) { isOpen.toggle() }
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Speech model").font(.system(size: 13)).foregroundStyle(Theme.secondaryText)
                    Text(store.defaultModel?.title ?? "None yet")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(Theme.text)
                    if let model = store.defaultModel {
                        Text(model.summary).font(.system(size: 13)).foregroundStyle(Theme.secondaryText)
                    }
                }
                Spacer()
                Image(systemName: "chevron.down")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Theme.secondaryText)
                    .rotationEffect(.degrees(isOpen ? 180 : 0))
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityHint(isOpen ? "Closes the list" : "Shows the other models")
    }

    private var list: some View {
        VStack(alignment: .leading, spacing: 0) {
            // A short list doesn't need it.
            if store.available.count > 8 { SearchField(name: "Search models", text: $query).padding(.top, 6) }
            ScrollViewReader { reader in
                FadingScroll(maxHeight: 300) {
                    VStack(alignment: .leading, spacing: 0) {
                        section("On this \(Device.name)", matching.filter { store.installed.contains($0) && !$0.isOnline })
                        section("Suggested for \(store.language.title)", others.filter { $0 == store.suggested })
                        section("More for \(store.language.title)", others.filter { $0 != store.suggested })
                        section("Online", matching.filter(\.isOnline))
                    }
                }
                .onChange(of: candidate) { _, model in
                    // Its download button may have opened under the edge.
                    if let model { withAnimation(motion) { reader.scrollTo(model.id) } }
                }
            }
        }
        .padding(.horizontal, -8)
    }

    private func pick(_ model: SpeechModel) {
        if store.installed.contains(model) {
            store.makeDefault(model)
            candidate = nil
        } else {
            candidate = candidate == model ? nil : model
        }
    }

    private var matching: [SpeechModel] {
        store.available.filter { query.isEmpty || "\($0.title) \($0.summary)".localizedStandardContains(query) }
    }

    /// Not downloaded, and only the ones that know your language.
    private var others: [SpeechModel] {
        matching.filter { !store.installed.contains($0) && !$0.isOnline && $0.understands(store.language) }
    }

    @ViewBuilder private func section(_ title: String, _ models: [SpeechModel]) -> some View {
        if !models.isEmpty {
            Text(title)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Theme.secondaryText)
                .padding(EdgeInsets(top: 12, leading: 8, bottom: 4, trailing: 8))
                .accessibilityAddTraits(.isHeader)
            ForEach(models) { model in
                ModelRow(store: store, model: model, isCandidate: model == candidate) {
                    withAnimation(motion) { pick(model) }
                }
            }
        }
    }
}

private struct ModelRow: View {
    let store: ModelStore
    let model: SpeechModel
    let isCandidate: Bool
    let onSelect: () -> Void
    @State private var isHovered = false

    private var isInstalled: Bool { store.installed.contains(model) }
    private var isUsed: Bool { store.defaultModel == model }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Button(action: onSelect) { details.contentShape(.rect) }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(isUsed ? .isSelected : [])
                if store.isRemovable(model) {
                    IconButton(title: model.isOnline ? "Forget the key" : "Remove from this \(Device.name)", systemImage: "trash.fill") { store.remove(model) }
                }
            }
            if isCandidate, !isInstalled, model.isOnline {
                GroqKeyForm(store: store, model: model, action: "Check and use").padding(.leading, 26).transition(.opacity)
            } else if isCandidate, !isInstalled, store.downloads[model] == nil {
                Button("Download and use") { Task { await store.download(model, isUsedAfter: true) } }
                    .buttonStyle(PrimaryButtonStyle())
                    .frame(width: 170)
                    .padding(.leading, 26)
                    .transition(.opacity)
            }
        }
        .padding(8)
        .background(isHovered || isCandidate ? Theme.hover : .clear, in: .rect(cornerRadius: 9))
        .onHover { isHovered = $0 }
    }

    private var details: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.text)
                .opacity(isUsed ? 1 : 0)
                .frame(width: 18)
            VStack(alignment: .leading, spacing: 2) {
                Text(model.title).font(.system(size: 14, weight: .medium)).foregroundStyle(Theme.text)
                Text("\(model.summary). \(model.coverage)")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.secondaryText)
                    .multilineTextAlignment(.leading)
            }
            Spacer(minLength: 8)
            if isUsed || !isInstalled {
                Text(isUsed ? "In use" : model.downloadSize).font(.system(size: 13)).foregroundStyle(Theme.secondaryText)
            }
        }
    }
}

private struct DownloadLine: View {
    let title: String
    let download: ModelDownload

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.system(size: 13).monospacedDigit()).foregroundStyle(Theme.secondaryText)
            ThinProgressBar(fraction: download.fraction, isBusy: download == .preparing)
        }
    }
}
