import FluidAudio
import Foundation

/// Runs the Parakeet models through FluidAudio.
public actor FluidSpeechService: SpeechTranscribing {
    private var loaded: (model: SpeechModel, manager: AsrManager)?
    private var loading: (model: SpeechModel, task: Task<AsrManager, Error>)?
    private var reuse = BatchWindowReuseContext()

    public init() {}

    public func prepare(_ model: SpeechModel) async throws {
        _ = try await manager(for: model)
    }

    public func beginRecording() {
        reuse = BatchWindowReuseContext()
    }

    public func transcribe(_ samples: [Float], with model: SpeechModel) async throws -> String {
        let manager = try await manager(for: model)
        // The model refuses clips under a third of a second, so very short ones get trailing silence.
        let missing = max(0, SampleConverter.sampleRate - samples.count)
        let padded = missing == 0 ? samples : samples + [Float](repeating: 0, count: missing)
        var state = TdtDecoderState.make(decoderLayers: await manager.decoderLayerCount)
        let result = try await manager.transcribe(padded, decoderState: &state, reuse: reuse)
        return result.text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func manager(for model: SpeechModel) async throws -> AsrManager {
        if let loaded, loaded.model == model { return loaded.manager }
        if let loading, loading.model == model { return try await loading.task.value }

        let task = Task.detached(priority: .userInitiated) {
            let manager = AsrManager(config: .default)
            try await manager.loadModels(try model.load())
            return manager
        }
        loading = (model, task)
        defer { if loading?.model == model { loading = nil } }
        let manager = try await task.value
        loaded = (model, manager)
        return manager
    }
}

public struct FluidModelManager: SpeechModelManaging {
    public init() {}

    public func isInstalled(_ model: SpeechModel) -> Bool {
        AsrModels.modelsExist(at: directory(of: model), version: model.version)
    }

    public func isSupported(_ model: SpeechModel) -> Bool {
        if model == .parakeetRedux, #unavailable(macOS 15) { return false }
        return true
    }

    public func download(_ model: SpeechModel, onProgress: @escaping @Sendable (ModelDownload) -> Void) async throws {
        _ = Self.pinnedRegistry
        try await ModelHub.download(model.repo, to: directory(of: model).deletingLastPathComponent()) { progress in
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
            _ = try model.load()
        } catch let error as DamagedModel {
            // Otherwise the next try would keep the bad files.
            try? remove(model)
            throw error
        }
    }

    public func remove(_ model: SpeechModel) throws {
        let folder = directory(of: model)
        guard FileManager.default.fileExists(atPath: folder.path) else { return }
        try FileManager.default.removeItem(at: folder)
    }

    /// Always the same site and versions. FluidAudio would otherwise take the site from the environment, and the newest files.
    private static let pinnedRegistry: Void = {
        ModelRegistry.baseURL = "https://huggingface.co"
        ModelRegistry.revisionOverrides = Dictionary(
            uniqueKeysWithValues: SpeechModel.allCases.map { ($0.manifest.repository, $0.manifest.revision) })
    }()

    private func directory(of model: SpeechModel) -> URL {
        AsrModels.defaultCacheDirectory(for: model.version)
    }
}

private extension SpeechModel {
    var version: AsrModelVersion {
        switch self {
        case .parakeetV2: .v2
        case .parakeetUltra: .ultra
        case .parakeetRedux: .redux
        }
    }

    var repo: Repo {
        switch self {
        case .parakeetV2: .parakeetV2
        case .parakeetUltra: .parakeetUltra
        case .parakeetRedux: .parakeetRedux
        }
    }

    /// Checks every file, then loads it. loadLocal reads from disk only; FluidAudio's other loaders may go online.
    func load() throws -> AsrModels {
        let folder = AsrModels.defaultCacheDirectory(for: version)
        guard try ModelIntegrity.isIntact(folder, files: manifest.files) else { throw DamagedModel() }
        return try AsrModels.loadLocal(from: folder, version: version)
    }
}
