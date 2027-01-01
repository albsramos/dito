import FluidAudio
import Foundation

/// Runs the speech models through FluidAudio, one at a time.
public actor FluidSpeechService: SpeechTranscribing {
    private var loaded: (model: SpeechModel, engine: any SpeechEngine)?
    private var loading: (model: SpeechModel, task: Task<any SpeechEngine, Error>)?

    public init() {}

    public func prepare(_ model: SpeechChoice) async throws {
        _ = try await engine(for: try Self.local(model))
    }

    /// Gives back the memory. The next recording loads the model again.
    func unload() { loaded = nil }

    public func beginRecording() async {
        await loaded?.engine.beginRecording()
    }

    public func transcribe(_ samples: [Float], with model: SpeechChoice) async throws -> String {
        let engine = try await engine(for: try Self.local(model))
        // Parakeet refuses clips under a third of a second, so very short ones get trailing silence.
        let missing = max(0, SampleConverter.sampleRate - samples.count)
        let padded = missing == 0 ? samples : samples + [Float](repeating: 0, count: missing)
        return try await engine.transcribe(padded).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func local(_ choice: SpeechChoice) throws -> SpeechModel {
        guard let model = choice.local else { throw CocoaError(.featureUnsupported) }
        return model
    }

    private func engine(for model: SpeechModel) async throws -> any SpeechEngine {
        if let loaded, loaded.model == model { return loaded.engine }
        if let loading, loading.model == model { return try await loading.task.value }

        let task = Task.detached(priority: .userInitiated) { try await model.load() }
        loading = (model, task)
        defer { if loading?.model == model { loading = nil } }
        let engine = try await task.value
        loaded = (model, engine)
        return engine
    }
}

public struct FluidModelManager: SpeechModelManaging {
    public init() {}

    public func isInstalled(_ model: SpeechModel) -> Bool {
        model.manifest.files.keys.allSatisfy { FileManager.default.fileExists(atPath: model.folder.appending(path: $0).path) }
    }

    public func isSupported(_ model: SpeechModel) -> Bool {
        switch model {
        case .parakeetV2, .parakeetUltra: return true
        case .parakeetUnified:
            #if os(iOS)
            // It doesn't load on some iPhones.
            return false
            #else
            return true
            #endif
        case .parakeetRedux, .phonon2, .cohereNano:
            if #available(macOS 15, iOS 18, *) { return true }
            return false
        }
    }

    public func download(_ model: SpeechModel, onProgress: @escaping @Sendable (ModelDownload) -> Void) async throws {
        _ = Self.pinnedRegistry
        try await ModelHub.download(
            model.repo, to: MLModelConfigurationUtils.defaultModelsDirectory(), variant: model.variant
        ) { progress in
            switch progress.phase {
            case .listing: onProgress(.downloading(0))
            // FluidAudio counts the download as the first half of the work.
            case .downloading(_, let totalFiles):
                if totalFiles > 0 { onProgress(.downloading(min(1, progress.fractionCompleted * 2))) }
            case .compiling: break
            }
        }
        onProgress(.preparing)
        do {
            // The first load takes seconds, so it happens now instead of during the first dictation.
            _ = try await model.load()
        } catch let error as DamagedModel {
            // Otherwise the next try would keep the bad files.
            try? remove(model)
            throw error
        }
    }

    public func remove(_ model: SpeechModel) throws {
        guard FileManager.default.fileExists(atPath: model.folder.path) else { return }
        try FileManager.default.removeItem(at: model.folder)
    }

    /// Always the same site and versions. FluidAudio would otherwise take the site from the environment, and the newest files.
    private static let pinnedRegistry: Void = {
        ModelRegistry.baseURL = "https://huggingface.co"
        ModelRegistry.revisionOverrides = Dictionary(
            uniqueKeysWithValues: SpeechModel.allCases.map { ($0.manifest.repository, $0.manifest.revision) })
    }()
}
