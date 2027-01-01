import Foundation
import Observation

/// Your language, the speech models on this Mac, the providers you connected, and which model is the default.
@MainActor
@Observable
public final class ModelStore {
    public private(set) var language: SpokenLanguage
    public private(set) var defaultModel: SpeechChoice?
    public private(set) var installed: Set<SpeechModel> = []
    public private(set) var downloads: [SpeechModel: ModelDownload] = [:]
    public private(set) var errorMessage: String?
    public private(set) var connected: Set<Provider> = []
    /// Your own server, if you added one.
    public private(set) var endpoint: CustomEndpoint?
    /// Checking a key.
    public private(set) var isConnecting = false
    public private(set) var connectProblem: String?
    /// As you typed them. Only the online models use them.
    public private(set) var words: String
    /// Whether a model on this Mac may finish a recording that a provider didn't.
    public private(set) var isFallbackChosen: Bool

    @ObservationIgnored private let manager: any SpeechModelManaging
    @ObservationIgnored private let providers: any ProviderManaging
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var work: [SpeechModel: Task<Void, Error>] = [:]

    public init(manager: any SpeechModelManaging, providers: (any ProviderManaging)? = nil, defaults: UserDefaults = .standard) {
        self.manager = manager
        self.providers = providers ?? NoProviders()
        self.defaults = defaults
        language = defaults.string(forKey: Self.languageKey).flatMap(SpokenLanguage.init) ?? .english
        words = defaults.string(forKey: Self.wordsKey) ?? ""
        isFallbackChosen = defaults.bool(forKey: Self.fallbackKey)
        installed = Set(SpeechModel.allCases.filter(manager.isInstalled))
        connected = Set(Provider.allCases.filter(self.providers.isConnected))
        endpoint = self.providers.endpoint
        defaultModel = defaults.string(forKey: "defaultModel").flatMap(SpeechChoice.init)
        if defaultModel.map(isUsable) != true { defaultModel = firstLocal }
    }

    public var available: [SpeechModel] { SpeechModel.allCases.filter(manager.isSupported) }
    public var suggested: SpeechModel { .suggested(for: language) }
    public var isReady: Bool { defaultModel != nil }

    public func models(of provider: Provider) -> [OnlineModel] {
        provider == .custom ? endpoint.map { [$0.onlineModel] } ?? [] : provider.models
    }

    /// Set when the default model doesn't know your language.
    public var mismatch: String? {
        guard let defaultModel, !defaultModel.understands(language) else { return nil }
        guard available.contains(suggested) else {
            return "Dictating in \(language.title) needs macOS 15 or later."
        }
        let action = installed.contains(suggested) ? "Switch to \(suggested.title)" : "Download \(suggested.title)"
        return "\(defaultModel.title) doesn't understand \(language.title). \(action) to dictate in \(language.title)."
    }

    public func choose(_ language: SpokenLanguage) {
        self.language = language
        defaults.set(language.rawValue, forKey: Self.languageKey)
    }

    nonisolated static let languageKey = "language"
    nonisolated static let wordsKey = "words"
    private static let fallbackKey = "isFallbackChosen"

    public func setWords(_ words: String) {
        self.words = words
        defaults.set(words, forKey: Self.wordsKey)
    }

    public func use(_ model: SpeechChoice) {
        guard isUsable(model) else { return }
        defaultModel = model
        defaults.set(model.id, forKey: "defaultModel")
    }

    private func isUsable(_ model: SpeechChoice) -> Bool {
        switch model {
        case .local(let model): installed.contains(model)
        case .online(let model): connected.contains(model.provider) && models(of: model.provider).contains(model)
        }
    }

    // MARK: Models on this device

    /// Your current model keeps working until the new one is ready.
    public func download(_ model: SpeechModel, isUsedAfter: Bool = false) async {
        guard downloads[model] == nil, !installed.contains(model) else { return }
        errorMessage = nil
        downloads[model] = .downloading(0)
        let task = Task { [manager] in
            try await manager.download(model) { step in
                Task { @MainActor [weak self] in
                    guard let self, let current = self.downloads[model] else { return }
                    self.downloads[model] = current.advanced(to: step)
                }
            }
            try Task.checkCancellation()
        }
        work[model] = task
        do {
            try await task.value
            installed.insert(model)
            if defaultModel == nil || isUsedAfter { use(.local(model)) }
        } catch {
            if task.isCancelled {
                // What has arrived so far would only take up space.
                try? manager.remove(model)
            } else {
                errorMessage = "Couldn't download \(model.title). \(error.localizedDescription)"
            }
        }
        work[model] = nil
        downloads[model] = nil
    }

    public func cancelDownload(_ model: SpeechModel) { work[model]?.cancel() }

    /// Not the one in use.
    public func isRemovable(_ model: SpeechModel) -> Bool { installed.contains(model) && defaultModel != .local(model) }

    public func remove(_ model: SpeechModel) {
        guard isRemovable(model) else { return }
        do {
            try manager.remove(model)
            installed.remove(model)
        } catch {
            errorMessage = "Couldn't remove \(model.title). \(error.localizedDescription)"
        }
    }

    /// The files were changed or damaged since the download.
    public func discard(_ model: SpeechModel) {
        try? manager.remove(model)
        installed.remove(model)
        if defaultModel == .local(model) { defaultModel = firstLocal }
        errorMessage = "\(model.title) was changed since you downloaded it, so Dito removed it. Download it again to be safe."
    }

    /// Never a provider, because your voice only goes online if you say so.
    private var firstLocal: SpeechChoice? { (knowing(language) ?? SpeechModel.allCases.first(where: installed.contains)).map { .local($0) } }

    private func knowing(_ language: SpokenLanguage) -> SpeechModel? {
        installed.contains(suggested) ? suggested : SpeechModel.allCases.first { installed.contains($0) && $0.understands(language) }
    }

    // MARK: Providers

    /// Saves a key if the provider accepts it. What you use doesn't change until you pick one of its models.
    @discardableResult
    public func connect(_ provider: Provider, key: String, address: String = "", model: String = "") async -> Bool {
        let key = key.trimmingCharacters(in: .whitespacesAndNewlines)
        // Your own server may not need a key.
        guard !isConnecting, !key.isEmpty || provider == .custom else { return false }
        connectProblem = nil
        isConnecting = true
        defer { isConnecting = false }
        do {
            let new = provider == .custom ? try CustomEndpoint(address: address, model: model) : nil
            try await providers.connect(provider, key: key, endpoint: new)
        } catch {
            connectProblem = error.localizedDescription
        }
        // Read back, because part of it may have worked.
        refresh(provider)
        return connectProblem == nil
    }

    public func forgetConnectProblem() { connectProblem = nil }

    public func disconnect(_ provider: Provider) {
        do { try providers.disconnect(provider) } catch {
            errorMessage = "Couldn't forget the key for \(provider.name). \(error.localizedDescription)"
        }
        refresh(provider)
    }

    private func refresh(_ provider: Provider) {
        if providers.isConnected(provider) { connected.insert(provider) } else { connected.remove(provider) }
        if provider == .custom { endpoint = providers.endpoint }
        guard let defaultModel, defaultModel.provider == provider, !isUsable(defaultModel) else { return }
        // A server's model may have a new name. Without the server, a model on this Mac takes over.
        if connected.contains(provider), let model = models(of: provider).first { use(.online(model)) } else { self.defaultModel = firstLocal }
    }

    // MARK: Fallback

    /// The model on this device that knows your language, if there is one.
    public var spare: SpeechModel? { knowing(language) }
    /// The one that may finish a recording when a provider can't. Nil unless you turned that on.
    public var fallback: SpeechModel? { isFallbackChosen ? spare : nil }

    public func setFallback(_ isOn: Bool) {
        isFallbackChosen = isOn
        defaults.set(isOn, forKey: Self.fallbackKey)
    }

    /// Every model and key, and anything left from a download that didn't finish.
    public func removeAll() throws {
        for provider in Provider.allCases {
            try providers.disconnect(provider)
            connected.remove(provider)
        }
        endpoint = nil
        for model in SpeechModel.allCases {
            try manager.remove(model)
            installed.remove(model)
        }
        defaultModel = nil
    }
}
