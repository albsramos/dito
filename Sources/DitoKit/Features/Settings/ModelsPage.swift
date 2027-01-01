#if os(macOS)
import SwiftUI

/// Your language, the model in use, and the others: on this Mac on one side, online on the other.
struct ModelsPage: View {
    let store: ModelStore
    @State private var connecting: Provider?
    /// Nil until the page is measured.
    @State private var isNarrow: Bool?
    @Environment(\.accessibilityReduceMotion) private var isMotionReduced

    /// Whatever makes a list taller or shorter. What's below then slides instead of jumping.
    private struct Change: Equatable {
        let model: SpeechChoice?
        let installed: Set<SpeechModel>
        let connected: Set<Provider>
        let downloading: Set<SpeechModel>
        let notices: [String?]
    }

    private var change: Change {
        Change(
            model: store.defaultModel, installed: store.installed, connected: store.connected,
            downloading: Set(store.downloads.keys), notices: [store.errorMessage, store.mismatch])
    }

    private var motion: Animation? { isMotionReduced ? nil : .smooth(duration: 0.35) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                title
                if let notice = store.errorMessage ?? store.mismatch { Notice(text: notice).transition(.opacity) }
                if let model = store.defaultModel { Tile { CurrentModel(model: model) } }
                lists
                Tile { FallbackRow(store: store) }
            }
            .padding(EdgeInsets(top: 24, leading: 22, bottom: 22, trailing: 22))
            .inColumn()
            .animation(motion, value: change)
        }
        .scrollIndicators(.never)
        .onGeometryChange(for: Bool.self) { $0.size.width < 760 } action: { isNarrowNow in
            withAnimation(isNarrow == nil ? nil : motion) { isNarrow = isNarrowNow }
        }
        .sheet(item: $connecting) { ConnectSheet(store: store, provider: $0) }
    }

    private var title: some View {
        HStack(spacing: 12) {
            PageTitle(title: "Models", caption: "Choose how Dito turns your voice into text.")
            Spacer(minLength: 0)
            LanguagePicker(selection: store.language, onSelect: store.choose)
        }
    }

    private var lists: some View {
        let layout = isNarrow ?? true ? AnyLayout(VStackLayout(spacing: 22)) : AnyLayout(HStackLayout(alignment: .top, spacing: 16))
        return layout {
            VStack(alignment: .leading, spacing: 12) {
                heading("On this Mac", "Download once. Use without internet.") { PlaceBadge(provider: nil) }
                Tile(padding: 0) { LocalModelList(store: store) }
            }
            VStack(alignment: .leading, spacing: 12) {
                heading("Online, with your own key", "Your keys are saved in the macOS Keychain.") {
                    Text("Optional").font(.system(size: 13)).foregroundStyle(Theme.secondaryText)
                }
                Tile(padding: 0) { ProviderList(store: store) { connecting = $0 } }
            }
        }
    }

    private func heading(_ title: String, _ caption: String, @ViewBuilder side: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.text)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 8)
                side()
            }
            .frame(height: 22)
            Text(caption).font(.system(size: 13)).foregroundStyle(Theme.secondaryText)
        }
    }
}

private struct CurrentModel: View {
    let model: SpeechChoice

    var body: some View {
        HStack(spacing: 14) {
            if let provider = model.provider {
                ProviderMark(provider: provider, size: 42)
            } else {
                Image(systemName: "laptopcomputer")
                    .font(.system(size: 18))
                    .foregroundStyle(Theme.text)
                    .frame(width: 42, height: 42)
                    .background(Theme.hover, in: .rect(cornerRadius: 10))
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text("Current model").font(.system(size: 12)).foregroundStyle(Theme.secondaryText)
                // The badge goes below a long name instead of squeezing it.
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 10) { name; PlaceBadge(provider: model.provider) }
                    VStack(alignment: .leading, spacing: 5) { name; PlaceBadge(provider: model.provider) }
                }
                Text(model.provider.map { "Online at \($0.name), with your key" } ?? "On this Mac. Works without internet")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.secondaryText)
            }
            Spacer(minLength: 0)
        }
    }

    private var name: some View {
        Text(model.title).font(.system(size: 17, weight: .semibold)).foregroundStyle(Theme.text).lineLimit(1)
    }
}

/// Lets a model on this Mac finish what a provider couldn't.
private struct FallbackRow: View {
    let store: ModelStore

    private var isAvailable: Bool { store.spare != nil }

    var body: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Use this Mac if an online provider can't be reached")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Theme.text)
                Text(caption).font(.system(size: 13)).foregroundStyle(Theme.secondaryText)
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Toggle("Use this Mac if an online provider can't be reached", isOn: Binding { store.fallback != nil } set: { store.setFallback($0) })
                .tint(Theme.accent)
                .toggleStyle(.switch)
                .labelsHidden()
        }
        .opacity(isAvailable ? 1 : 0.5)
        .disabled(!isAvailable)
    }

    private var caption: String {
        if let spare = store.spare { return "\(spare.title) then finishes the same recording." }
        return store.installed.isEmpty ? "Download a model to use this." : "Download a model that knows \(store.language.title) to use this."
    }
}
#endif
