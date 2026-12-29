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
            // loadLocal reads from disk only. The other loaders may go online.
            let version = model.version
            let models = try AsrModels.loadLocal(from: AsrModels.defaultCacheDirectory(for: version), version: version)
            let manager = AsrManager(config: .default)
            try await manager.loadModels(models)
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
        try await AsrModels.download(version: model.version) { progress in
            switch progress.phase {
            case .listing: onProgress(.downloading(0))
            // FluidAudio counts the download as the first half and loading as the second.
            case .downloading(_, let totalFiles):
                if totalFiles > 0 { onProgress(.downloading(min(1, progress.fractionCompleted * 2))) }
            case .compiling: onProgress(.preparing)
            }
        }
    }

    public func remove(_ model: SpeechModel) throws {
        try FileManager.default.removeItem(at: directory(of: model))
    }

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
}
