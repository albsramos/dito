import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Takes the recording by itself, with everything else in the address.
struct DeepgramAPI: ProviderAPI {
    private static let address = URL(string: "https://api.deepgram.com/v1")!

    func transcription(of wav: Data, model: String, words: Vocabulary, language: SpokenLanguage?, key: String?) -> URLRequest {
        var parts = URLComponents(url: Self.address.appendingPathComponent("listen"), resolvingAgainstBaseURL: false)!
        var options = [("model", model), ("language", "multi"), ("smart_format", "true")]
        if let language { options.append(("language_hint", language.code)) }
        options += words.used.map { ("keyterm", $0) }
        parts.queryItems = options.map { URLQueryItem(name: $0.0, value: $0.1) }
        // A plus would be read as a space, so "C++" needs this.
        parts.percentEncodedQuery = parts.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        var request = request(parts.url!, key: key)
        request.httpMethod = "POST"
        request.setValue("audio/wav", forHTTPHeaderField: "Content-Type")
        request.httpBody = wav
        return request
    }

    func check(key: String?) -> URLRequest { request(Self.address.appendingPathComponent("projects"), key: key) }

    private func request(_ url: URL, key: String?) -> URLRequest {
        var request = URLRequest.asking(url)
        if let key { request.setValue("Token \(key)", forHTTPHeaderField: "Authorization") }
        return request
    }

    func text(in data: Data, isFaint: Bool, words: Vocabulary) throws -> String {
        try JSONDecoder().decode(Answer.self, from: data).results.channels.first?.alternatives.first?.transcript ?? ""
    }

    private struct Answer: Decodable {
        struct Results: Decodable { let channels: [Channel] }
        struct Channel: Decodable { let alternatives: [Alternative] }
        struct Alternative: Decodable { let transcript: String }
        let results: Results
    }
}
