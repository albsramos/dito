import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

struct ElevenLabsAPI: ProviderAPI {
    private static let address = URL(string: "https://api.elevenlabs.io/v1")!

    func transcription(of wav: Data, model: String, words: Vocabulary, language: SpokenLanguage?, key: String?) -> URLRequest {
        var request = request("speech-to-text", key: key)
        // Otherwise it also writes down sounds, such as (laughter).
        let fields = [(name: "model_id", value: model), (name: "tag_audio_events", value: "false")]
        request.send(fields + words.keyterms.map { (name: "keyterms", value: $0) }, wav: wav)
        return request
    }

    func check(key: String?) -> URLRequest { request("models", key: key) }

    private func request(_ path: String, key: String?) -> URLRequest {
        var request = URLRequest.asking(Self.address.appendingPathComponent(path))
        if let key { request.setValue(key, forHTTPHeaderField: "xi-api-key") }
        return request
    }

    func text(in data: Data, isFaint: Bool, words: Vocabulary) throws -> String {
        try JSONDecoder().decode(Answer.self, from: data).text
    }

    private struct Answer: Decodable { let text: String }
}
