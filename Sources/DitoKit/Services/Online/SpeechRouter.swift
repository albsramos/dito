#if os(macOS)
import Foundation

/// Sends each recording to the model you picked: one on this Mac, or one at a provider.
struct SpeechRouter: SpeechTranscribing {
    private let local = FluidSpeechService()
    private let online: OnlineSpeechService

    init(keys: any KeyKeeping = ProviderKeychain()) {
        online = OnlineSpeechService(
            keys: keys, endpoint: { ProviderManager(keys: keys).endpoint },
            words: { Vocabulary(UserDefaults.standard.string(forKey: ModelStore.wordsKey) ?? "") },
            // Nil until you choose one, so nobody is taken for an English speaker.
            language: { UserDefaults.standard.string(forKey: ModelStore.languageKey).flatMap(SpokenLanguage.init) })
    }

    func prepare(_ model: SpeechChoice) async throws {
        if model.isOnline { await local.unload() } else { try await local.prepare(model) }
    }

    func beginRecording() async {
        await local.beginRecording()
        await online.beginRecording()
    }

    func transcribe(_ samples: [Float], with model: SpeechChoice) async throws -> String {
        switch model {
        case .local:
            return try await local.transcribe(samples, with: model)
        case .online(let model):
            // A model on this Mac takes hundreds of megabytes of memory, for nothing while a provider does the work.
            await local.unload()
            return try await online.transcribe(samples, with: model)
        }
    }
}
#endif
