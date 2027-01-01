import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Why a provider didn't answer. Short enough for the notch.
enum OnlineProblem: LocalizedError, Equatable {
    case notConnected(Provider), refusedKey(Provider), limitReached(Provider), noCredit(Provider), unreachable(Provider)
    case failed(Provider, status: Int), unreadable(Provider)

    var errorDescription: String? {
        switch self {
        case .notConnected(let provider): "Connect \(provider.name) in Settings"
        case .refusedKey(let provider): "\(provider.title) refused the key"
        case .limitReached(let provider): "\(provider.title) says you've reached your limit"
        case .noCredit(let provider): "\(provider.title) says you're out of credit"
        case .unreachable(let provider): "Couldn't reach \(provider.name)"
        case .failed(let provider, let status): "\(provider.title) couldn't do that (error \(status))"
        case .unreadable(let provider): "Couldn't read \(provider.name)'s answer"
        }
    }
}

/// How one provider wants to be asked, and how it answers. To add a provider, write one of these.
protocol ProviderAPI: Sendable {
    /// Asks for the words in a recording. `language` is the one you chose, to be sent only as a hint. Some providers would
    /// write everything in that language instead, even when you speak another.
    func transcription(of wav: Data, model: String, words: Vocabulary, language: SpokenLanguage?, key: String?) -> URLRequest
    /// Asks something harmless that needs a key. No audio is sent.
    func check(key: String?) -> URLRequest
    /// The words in an answer. `isFaint` means that there was hardly any sound.
    func text(in answer: Data, isFaint: Bool, words: Vocabulary) throws -> String
}

extension Provider {
    /// `endpoint` is only for a custom server. Nil if that isn't set up.
    func api(endpoint: CustomEndpoint?) -> (any ProviderAPI)? {
        switch self {
        case .groq: OpenAIStyleAPI(address: URL(string: "https://api.groq.com/openai/v1")!, flavour: .whisper)
        case .openAI: OpenAIStyleAPI(address: URL(string: "https://api.openai.com/v1")!, flavour: .openAI)
        case .deepgram: DeepgramAPI()
        case .elevenLabs: ElevenLabsAPI()
        case .custom: endpoint.map { OpenAIStyleAPI(address: $0.address, flavour: .compatible) }
        }
    }
}

extension URLRequest {
    /// Long enough for a slow connection, short enough not to leave you waiting. A recording gets longer.
    static let patience = 20.0
    static func asking(_ url: URL) -> URLRequest { URLRequest(url: url, timeoutInterval: patience) }

    /// Fills in a form with a recording, as a web page would.
    mutating func send(_ fields: [(name: String, value: String)], wav: Data) {
        let boundary = "dito-\(UUID().uuidString)"
        var form = Data()
        for field in fields {
            form.append(Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"\(field.name)\"\r\n\r\n\(field.value)\r\n".utf8))
        }
        let file = "Content-Disposition: form-data; name=\"file\"; filename=\"speech.wav\"\r\nContent-Type: audio/wav"
        form.append(Data("--\(boundary)\r\n\(file)\r\n\r\n".utf8))
        form.append(wav)
        form.append(Data("\r\n--\(boundary)--\r\n".utf8))
        httpMethod = "POST"
        setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        httpBody = form
    }
}
