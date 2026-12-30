import Foundation
import Observation

/// Your language, which speech models are on this Mac, and which one is the default.
@MainActor
@Observable
public final class ModelStore {
    public private(set) var language: SpokenLanguage
    public private(set) var defaultModel: SpeechModel?
    public private(set) var installed: Set<SpeechModel> = []
    public private(set) var downloads: [SpeechModel: ModelDownload] = [:]
    public private(set) var errorMessage: String?

    @ObservationIgnored private let manager: any SpeechModelManaging
    @ObservationIgnored private let defaults: UserDefaults

    public init(manager: any SpeechModelManaging, defaults: UserDefaults = .standard) {
        self.manager = manager
        self.defaults = defaults
        language = defaults.string(forKey: "language").flatMap(SpokenLanguage.init) ?? .english
        installed = Set(SpeechModel.allCases.filter(manager.isInstalled))
        defaultModel = defaults.string(forKey: "defaultModel").flatMap(SpeechModel.init)
        if defaultModel.map(installed.contains) != true { defaultModel = firstUsable }
    }

    public var available: [SpeechModel] { SpeechModel.allCases.filter(manager.isSupported) }
    public var suggested: SpeechModel { .suggested(for: language) }
    public var isReady: Bool { defaultModel != nil }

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
        defaults.set(language.rawValue, forKey: "language")
    }

    public func makeDefault(_ model: SpeechModel) {
        guard installed.contains(model) else { return }
        defaultModel = model
        defaults.set(model.rawValue, forKey: "defaultModel")
    }

    /// Your current model keeps working until the new one is ready.
    public func download(_ model: SpeechModel, isUsedAfter: Bool = false) async {
        guard downloads[model] == nil, !installed.contains(model) else { return }
        errorMessage = nil
        downloads[model] = .downloading(0)
        do {
            try await manager.download(model) { step in
                Task { @MainActor [weak self] in
                    guard let self, let current = self.downloads[model] else { return }
                    self.downloads[model] = current.advanced(to: step)
                }
            }
            installed.insert(model)
            if defaultModel == nil || isUsedAfter { makeDefault(model) }
        } catch {
            errorMessage = "Couldn't download \(model.title). \(error.localizedDescription)"
        }
        downloads[model] = nil
    }

    public func remove(_ model: SpeechModel) {
        guard model != defaultModel else { return }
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
        if defaultModel == model { defaultModel = firstUsable }
        errorMessage = "\(model.title) was changed since you downloaded it, so Dito removed it. Download it again to be safe."
    }

    /// Every model, and anything left from a download that didn't finish.
    public func removeAll() throws {
        for model in SpeechModel.allCases {
            try manager.remove(model)
            installed.remove(model)
        }
        defaultModel = nil
    }

    private var firstUsable: SpeechModel? {
        SpeechModel.allCases.first { installed.contains($0) && $0.understands(language) }
            ?? SpeechModel.allCases.first(where: installed.contains)
    }
}
