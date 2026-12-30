import FluidAudio
import Foundation

/// A loaded model, whichever family it's from.
protocol SpeechEngine: Sendable {
    /// Forgets the previous recording.
    func beginRecording() async
    /// Transcribes everything recorded so far.
    func transcribe(_ samples: [Float]) async throws -> String
}

/// Parakeet, and the models trained from it.
actor ParakeetEngine: SpeechEngine {
    private let manager = AsrManager(config: .default)
    private var reuse = BatchWindowReuseContext()

    init(folder: URL, version: AsrModelVersion) async throws {
        // loadLocal reads from disk only; FluidAudio's other loaders may go online.
        try await manager.loadModels(try AsrModels.loadLocal(from: folder, version: version))
    }

    func beginRecording() { reuse = BatchWindowReuseContext() }

    func transcribe(_ samples: [Float]) async throws -> String {
        var state = TdtDecoderState.make(decoderLayers: await manager.decoderLayerCount)
        return try await manager.transcribe(samples, decoderState: &state, reuse: reuse).text
    }
}

/// Reads the whole recording every time, so it takes longer as the recording grows.
struct UnifiedEngine: SpeechEngine {
    private let manager = UnifiedAsrManager()

    init(folder: URL) async throws {
        try await manager.loadModels(from: folder)
    }

    func beginRecording() {}

    func transcribe(_ samples: [Float]) async throws -> String { try await manager.transcribe(samples) }
}

/// Works out the language by itself.
actor CohereEngine: SpeechEngine {
    private let pipeline = CoherePipeline()
    private let models: CoherePipeline.LoadedModels
    private var reuse = CohereWindowReuseContext()

    init(folder: URL) async throws {
        models = try await CoherePipeline.loadModels(
            encoderDir: folder, decoderDir: folder, vocabDir: folder,
            model: .transcribe2Nano, decoderVariant: .v5Int8, wordTimestamps: false)
    }

    func beginRecording() { reuse = CohereWindowReuseContext() }

    func transcribe(_ samples: [Float]) async throws -> String {
        // Cutting at pauses, because sliding windows lose whole sentences of Japanese and Chinese.
        try await pipeline.transcribeLong(
            audio: samples, models: models, language: nil, transcriptMode: .clean,
            chunking: .pauseAligned(), skipSilentWindows: true, reuse: reuse
        ).text
    }
}

extension SpeechModel {
    /// Where its files are kept.
    var folder: URL { MLModelConfigurationUtils.defaultModelsDirectory(for: repo) }

    var repo: Repo {
        switch self {
        case .parakeetV2: .parakeetV2
        case .parakeetUltra: .parakeetUltra
        case .parakeetRedux: .parakeetRedux
        case .parakeetUnified: .parakeetUnified
        case .barkClean: .bark3Clean
        case .phonon2: .phonon2
        case .phonon25: .phonon25
        case .cohereNano: .cohereTranscribe2NanoCoreml
        }
    }

    /// Which of the files in the repository to download, where there's a choice.
    var variant: String? {
        switch self {
        case .parakeetUnified: "offline"
        // Without the files for word timings.
        case .cohereNano: "base"
        default: nil
        }
    }

    /// Checks every file, then loads it. Never goes online.
    func load() async throws -> any SpeechEngine {
        guard try ModelIntegrity.isIntact(folder, files: manifest.files) else { throw DamagedModel() }
        return switch self {
        case .parakeetV2: try await ParakeetEngine(folder: folder, version: .v2)
        case .parakeetUltra: try await ParakeetEngine(folder: folder, version: .ultra)
        case .parakeetRedux: try await ParakeetEngine(folder: folder, version: .redux)
        case .barkClean: try await ParakeetEngine(folder: folder, version: .bark3Clean)
        case .phonon2: try await ParakeetEngine(folder: folder, version: .phonon2)
        case .phonon25: try await ParakeetEngine(folder: folder, version: .phonon25)
        case .parakeetUnified: try await UnifiedEngine(folder: folder)
        case .cohereNano: try await CohereEngine(folder: folder)
        }
    }
}
