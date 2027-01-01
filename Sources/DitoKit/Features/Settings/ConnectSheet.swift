#if os(macOS)
import SwiftUI

/// Where you paste a key. It's checked before it's saved, and nothing changes until you press Done.
struct ConnectSheet: View {
    let store: ModelStore
    @State private var provider: Provider
    /// The last provider that isn't your own server, to come back to.
    @State private var company: Provider
    /// You chose it, so Dito doesn't guess any more.
    @State private var isProviderChosen = false
    @State private var isConnected: Bool
    @State private var picked: OnlineModel?
    @State private var key = ""
    @State private var address: String
    @State private var model: String
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var isMotionReduced

    init(store: ModelStore, provider: Provider, key: String = "") {
        self.store = store
        _provider = State(initialValue: provider)
        _company = State(initialValue: provider == .custom ? .groq : provider)
        // Your own server's address can always be changed.
        let isConnected = provider != .custom && store.connected.contains(provider)
        _isConnected = State(initialValue: isConnected)
        _picked = State(initialValue: isConnected ? store.models(of: provider).first : nil)
        _key = State(initialValue: key)
        _address = State(initialValue: store.endpoint?.address.absoluteString ?? "")
        _model = State(initialValue: store.endpoint?.model ?? "")
    }

    private var isComplete: Bool { provider == .custom ? !address.isEmpty && !model.isEmpty : !key.isEmpty }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            header
            if !isConnected {
                Picker("How to connect", selection: Binding { provider == .custom } set: { choose($0 ? .custom : company) }) {
                    Text("Paste a key").tag(false)
                    Text("Custom endpoint").tag(true)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                fields.disabled(store.isConnecting)
                if let problem = store.connectProblem { Notice(text: problem).transition(.opacity) }
            } else {
                success
                ModelChoices(models: store.models(of: provider), picked: $picked)
            }
            Label(promise, systemImage: "key")
                .font(.system(size: 13))
                .foregroundStyle(Theme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            buttons
        }
        .padding(24)
        .frame(width: 460)
        .background(Theme.background)
        .animation(isMotionReduced ? nil : .smooth(duration: 0.3), value: isConnected)
        .animation(isMotionReduced ? nil : .smooth(duration: 0.3), value: provider)
        .onAppear(perform: store.forgetConnectProblem)
        .interactiveDismissDisabled(store.isConnecting)
    }

    private var header: some View {
        HStack(spacing: 14) {
            ProviderMark(provider: provider, size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(provider == .custom ? "Custom endpoint" : "Connect \(provider.title)")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Theme.text)
                    .accessibilityAddTraits(.isHeader)
                Text(caption)
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.secondaryText)
            }
        }
    }

    @ViewBuilder private var fields: some View {
        VStack(alignment: .leading, spacing: 14) {
            if provider == .custom {
                SheetField(title: "Address", example: "https://speech.example.com/v1", text: $address, onSubmit: connect)
                SheetField(title: "Model", example: "whisper-1", text: $model, onSubmit: connect)
                SheetField(title: "API key, if it needs one", example: store.endpoint == nil ? "" : "Enter it again", text: $key, isSecret: true, onSubmit: connect)
            } else {
                SheetField(title: "API key", example: "", text: $key, isSecret: true, onSubmit: connect)
                owner
            }
        }
        .onChange(of: key) { _, key in
            store.forgetConnectProblem()
            let key = key.trimmingCharacters(in: .whitespacesAndNewlines)
            if provider != .custom, !isProviderChosen, let owner = Provider.owner(of: key) { (provider, company) = (owner, owner) }
        }
    }

    private var owner: some View {
        HStack {
            let isKnown = Provider.owner(of: key.trimmingCharacters(in: .whitespacesAndNewlines)) == provider
            Text(isKnown ? "Looks like a key for \(provider.title)." : "For \(provider.title).")
                .font(.system(size: 13))
                .foregroundStyle(Theme.secondaryText)
            Spacer()
            Menu("Change") {
                ForEach(Provider.allCases.filter { $0 != .custom }) { other in Button(other.title) { choose(other) } }
            }
            .menuStyle(.button)
            .buttonStyle(.plain)
            .menuIndicator(.hidden)
            .fixedSize()
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(Theme.text)
            .accessibilityLabel("Change the provider")
        }
    }

    private var success: some View {
        HStack(spacing: 12) {
            Image(systemName: "checkmark.circle.fill").font(.system(size: 20)).foregroundStyle(Theme.Place.stays)
            VStack(alignment: .leading, spacing: 2) {
                Text("\(provider.title) is connected").font(.system(size: 14, weight: .medium)).foregroundStyle(Theme.text)
                Text("No audio was sent to check it.").font(.system(size: 13)).foregroundStyle(Theme.secondaryText)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(Theme.Place.staysFill, in: .rect(cornerRadius: 10))
        .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(Theme.Place.staysBorder) }
        .accessibilityElement(children: .combine)
    }

    private var caption: String {
        if isConnected { return "Pick the model to use." }
        return provider == .custom ? "Any server that answers like OpenAI's." : "Paste your own \(provider.title) key."
    }

    private var promise: String { "Keys are saved in your macOS Keychain. Your recordings go only to \(provider.name)." }

    private var buttons: some View {
        HStack(spacing: 10) {
            if !isConnected, let page = provider.keyPage.flatMap(URL.init) {
                Link(destination: page) { Label("Get a key", systemImage: "arrow.up.right").labelStyle(.titleAndIcon) }
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Theme.text)
            }
            Spacer()
            Button(isConnected ? "Not now" : "Cancel") { dismiss() }
                .buttonStyle(OutlineButtonStyle())
                .keyboardShortcut(.cancelAction)
                .disabled(store.isConnecting)
            Button(isConnected ? "Use it" : store.isConnecting ? "Checking" : "Connect", action: isConnected ? finish : connect)
                .buttonStyle(PrimaryButtonStyle())
                .keyboardShortcut(.defaultAction)
                .frame(width: 104)
                .disabled(store.isConnecting || (!isConnected && !isComplete))
        }
    }

    private func choose(_ new: Provider) {
        store.forgetConnectProblem()
        // A key for one provider isn't left in the form for another server.
        if (new == .custom) != (provider == .custom) { key = "" }
        provider = new
        if new != .custom { (company, isProviderChosen) = (new, true) }
    }

    private func connect() {
        guard isComplete, !store.isConnecting else { return }
        let asked = provider
        Task {
            guard await store.connect(asked, key: key, address: address, model: model) else { return }
            key = ""
            picked = store.models(of: asked).first
            (provider, isConnected) = (asked, true)
        }
    }

    private func finish() {
        if let picked { store.use(.online(picked)) }
        dismiss()
    }
}

private struct SheetField: View {
    let title: String
    let example: String
    @Binding var text: String
    var isSecret = false
    let onSubmit: () -> Void
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title).font(.system(size: 13, weight: .medium)).foregroundStyle(Theme.text).accessibilityHidden(true)
            field
                .textFieldStyle(.plain)
                .font(.system(size: 14))
                .foregroundStyle(Theme.text)
                .focused($isFocused)
                .onSubmit(onSubmit)
                .padding(.horizontal, 12)
                .frame(height: 36)
                .background(Theme.raised, in: .rect(cornerRadius: 8))
                .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(isFocused ? Theme.secondaryText : Theme.border) }
        }
    }

    @ViewBuilder private var field: some View {
        let prompt = Text(example).foregroundStyle(Theme.secondaryText)
        if isSecret { SecureField(title, text: $text, prompt: prompt) } else { TextField(title, text: $text, prompt: prompt) }
    }
}

private struct ModelChoices: View {
    let models: [OnlineModel]
    @Binding var picked: OnlineModel?

    var body: some View {
        VStack(spacing: 0) {
            ForEach(models) { model in
                if model != models.first { Theme.rule.frame(height: 1) }
                Button { picked = model } label: {
                    HStack(spacing: 12) {
                        Image(systemName: picked == model ? "largecircle.fill.circle" : "circle")
                            .foregroundStyle(picked == model ? Theme.text : Theme.secondaryText)
                        Text(model.title).foregroundStyle(Theme.text)
                        Spacer()
                        Text(model.summary).foregroundStyle(Theme.secondaryText)
                    }
                    .font(.system(size: 14))
                    .padding(.horizontal, 14)
                    .frame(height: 42)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(picked == model ? .isSelected : [])
            }
        }
        .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(Theme.rule) }
    }
}
#endif
