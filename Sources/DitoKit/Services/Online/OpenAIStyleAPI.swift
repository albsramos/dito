import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// OpenAI's way of asking, which Groq and many servers share.
struct OpenAIStyleAPI: ProviderAPI {
    enum Flavour {
        /// Says how sure it is of each part, so made-up words can be left out.
        case whisper
        /// Takes your words as a list, and your language as a hint.
        case openAI
        /// Only what every such server understands.
        case compatible
    }

    let address: URL
    let flavour: Flavour

    func transcription(of wav: Data, model: String, words: Vocabulary, language: SpokenLanguage?, key: String?) -> URLRequest {
        var request = request("audio/transcriptions", key: key)
        var fields = [(name: "model", value: model), (name: "response_format", value: flavour == .whisper ? "verbose_json" : "json")]
        if flavour == .openAI {
            if let language { fields.append((name: "languages[]", value: language.code)) }
            fields += words.used.map { (name: "keywords[]", value: $0) }
        } else {
            fields.append((name: "temperature", value: "0"))
            if let prompt = words.prompt { fields.append((name: "prompt", value: prompt)) }
        }
        request.send(fields, wav: wav)
        return request
    }

    func check(key: String?) -> URLRequest { request("models", key: key) }

    private func request(_ path: String, key: String?) -> URLRequest {
        var request = URLRequest.asking(address.appendingPathComponent(path))
        if let key { request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization") }
        return request
    }

    /// Leaves out what Whisper itself doubts anyone said. For a faint sound it may guess, or repeat your own words back.
    func text(in data: Data, isFaint: Bool, words: Vocabulary) throws -> String {
        let answer = try JSONDecoder().decode(Answer.self, from: data)
        guard flavour == .whisper, let segments = answer.segments else { return answer.text }
        return segments.filter { segment in
            if segment.avg_logprob > -0.4 { return true }
            if isFaint || words.covers(segment.text) { return false }
            return segment.no_speech_prob < 0.6 || segment.avg_logprob > -0.5
        }.map(\.text).joined()
    }

    private struct Answer: Decodable {
        struct Segment: Decodable {
            let text: String
            let no_speech_prob: Double
            let avg_logprob: Double
        }
        let text: String
        let segments: [Segment]?

        private enum Key: CodingKey { case text, segments }
        init(from decoder: Decoder) throws {
            let answer = try decoder.container(keyedBy: Key.self)
            text = try answer.decode(String.self, forKey: .text)
            // Other servers write these differently, and the words matter more.
            segments = try? answer.decode([Segment].self, forKey: .segments)
        }
    }
}
