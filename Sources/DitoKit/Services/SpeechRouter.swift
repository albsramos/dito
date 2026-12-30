#if os(macOS)
import Foundation

/// Sends each recording to the model you picked: one on this Mac, or Groq.
struct SpeechRouter: SpeechTranscribing {
    private let local = FluidSpeechService()
    private let groq = GroqSpeechService(key: GroqKeychain()) {
        Vocabulary(UserDefaults.standard.string(forKey: ModelStore.wordsKey) ?? "")
    }

    func prepare(_ model: SpeechModel) async throws {
        if model.isOnline { await local.unload() } else { try await local.prepare(model) }
    }

    func beginRecording() async {
        await local.beginRecording()
        await groq.beginRecording()
    }

    func transcribe(_ samples: [Float], with model: SpeechModel) async throws -> String {
        guard model.isOnline else { return try await local.transcribe(samples, with: model) }
        // A model on this Mac takes hundreds of megabytes of memory, for nothing while Groq is in use.
        await local.unload()
        return try await groq.transcribe(samples, with: model)
    }
}

/// The models on this Mac, and Groq, which counts as installed once there's a key.
struct SpeechModelManager: SpeechModelManaging {
    private let local = FluidModelManager()
    private let key = GroqKeychain()

    func isInstalled(_ model: SpeechModel) -> Bool { model.isOnline ? key.isSaved : local.isInstalled(model) }
    func isSupported(_ model: SpeechModel) -> Bool { model.isOnline || local.isSupported(model) }
    func remove(_ model: SpeechModel) throws { try model.isOnline ? key.remove() : local.remove(model) }

    func download(_ model: SpeechModel, onProgress: @escaping @Sendable (ModelDownload) -> Void) async throws {
        try await local.download(model, onProgress: onProgress)
    }

    func connect(_ model: SpeechModel, key new: String) async throws {
        try await GroqSpeechService(key: key).check(new)
        try key.save(new)
    }
}
#endif
