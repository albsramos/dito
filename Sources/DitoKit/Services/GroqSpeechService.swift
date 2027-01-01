#if os(macOS)
import Foundation

/// Why Groq didn't answer. Short enough for the notch.
enum GroqProblem: LocalizedError, Equatable {
    case noKey, refusedKey, limitReached, unreachable, failed(Int)

    var errorDescription: String? {
        switch self {
        case .noKey: "Add your Groq key in Settings"
        case .refusedKey: "Groq refused the key"
        case .limitReached: "Groq's limit is reached. Wait a little"
        case .unreachable: "Couldn't reach Groq"
        case .failed(let status): "Groq couldn't do that (error \(status))"
        }
    }
}

/// Sends recordings to Groq, which transcribes them with Whisper. The audio goes from memory to Groq and is never saved here.
actor GroqSpeechService {
    typealias Send = @Sendable (URLRequest) async throws -> (Data, URLResponse)

    private static let address = URL(string: "https://api.groq.com/openai/v1")!
    /// Ten minutes. Groq's free plan takes files up to 25 MB, and this is 19.
    static let longestPart = 600 * SampleConverter.sampleRate

    private let key: any GroqKeyKeeping
    private let words: @Sendable () -> Vocabulary
    private let send: Send
    /// The last recording's answer, so asking again about the same words costs nothing.
    private var last: (question: Int, task: Task<String, Error>)?

    init(key: any GroqKeyKeeping, words: @escaping @Sendable () -> Vocabulary = { Vocabulary("") }, send: Send? = nil) {
        self.key = key
        self.words = words
        // Ephemeral, so no cookies or cache are kept.
        let session = URLSession(configuration: .ephemeral)
        self.send = send ?? { try await session.data(for: $0) }
    }

    func beginRecording() { last = nil }

    /// Groq works out the language by itself.
    func transcribe(_ samples: [Float], with model: SpeechModel) async throws -> String {
        let words = words()
        var hasher = Hasher()
        hasher.combine(samples)
        hasher.combine(model)
        hasher.combine(words.prompt)
        let id = hasher.finalize()
        if let last, last.question == id { return try await last.task.value }
        let task = Task { try await text(of: samples, model: model, words: words) }
        last = (id, task)
        do {
            return try await task.value
        } catch {
            // So the next try asks again.
            if last?.question == id { last = nil }
            throw error
        }
    }

    /// Asks Groq whether it accepts a key. No audio is sent.
    func check(_ key: String) async throws {
        _ = try await answer(to: request("models", key: key))
    }

    private func text(of samples: [Float], model: SpeechModel, words: Vocabulary) async throws -> String {
        guard let key = key.read() else { throw GroqProblem.noKey }
        var texts: [String] = []
        for part in Self.parts(of: samples) where Self.loudest(in: part) > 0 {
            var request = request("audio/transcriptions", key: key)
            let boundary = "dito-\(UUID().uuidString)"
            request.httpMethod = "POST"
            request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
            request.httpBody = Self.form(boundary: boundary, wav: Self.wav(part), model: model, prompt: words.prompt)
            texts.append(try Self.text(in: try await answer(to: request), isFaint: Self.loudest(in: part) < 0.25, words: words))
        }
        return texts.filter { !$0.isEmpty }.joined(separator: " ")
    }

    private func request(_ path: String, key: String) -> URLRequest {
        var request = URLRequest(url: Self.address.appending(path: path), timeoutInterval: 20)
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        return request
    }

    private func answer(to request: URLRequest, isRetry: Bool = false) async throws -> Data {
        let data: Data, status: Int
        do {
            let (body, response) = try await send(request)
            (data, status) = (body, (response as? HTTPURLResponse)?.statusCode ?? 0)
        } catch let error as URLError {
            // An old connection that Groq has closed fails like this once.
            if error.code == .networkConnectionLost, !isRetry { return try await answer(to: request, isRetry: true) }
            throw GroqProblem.unreachable
        }
        switch status {
        case 200: return data
        case 401, 403: throw GroqProblem.refusedKey
        case 429: throw GroqProblem.limitReached
        case 500... where !isRetry: return try await answer(to: request, isRetry: true)
        default: throw GroqProblem.failed(status)
        }
    }
}

// What goes to Groq and what comes back.
extension GroqSpeechService {
    /// The loudest tenth of a second, from 0 to 1. At 0 there's only room noise, which isn't sent: Whisper makes up words for it.
    static func loudest(in samples: [Float]) -> Float {
        let length = SampleConverter.sampleRate / 10
        return stride(from: 0, to: samples.count, by: length).map {
            VoiceShape.loudness(of: Array(samples[$0..<min($0 + length, samples.count)]))
        }.max() ?? 0
    }

    /// Cuts a long recording where it's quietest, so no word is split.
    static func parts(of samples: [Float], longest: Int = longestPart) -> [[Float]] {
        var parts: [[Float]] = []
        var start = 0
        let step = max(1, min(SampleConverter.sampleRate / 10, longest / 20))
        while samples.count - start > longest {
            let end = start + longest
            let places = stride(from: end - longest / 20, through: end - step, by: step)
            func power(at place: Int) -> Float { samples[place..<place + step].reduce(0) { $0 + $1 * $1 } }
            let cut = (places.min { power(at: $0) < power(at: $1) } ?? end - step) + step / 2
            parts.append(Array(samples[start..<cut]))
            start = cut
        }
        parts.append(Array(samples[start...]))
        return parts
    }

    /// 16-bit mono WAV.
    static func wav(_ samples: [Float]) -> Data {
        var data = Data(capacity: 44 + samples.count * 2)
        func add<Number: FixedWidthInteger>(_ number: Number) {
            withUnsafeBytes(of: number.littleEndian) { data.append(contentsOf: $0) }
        }
        let (rate, size) = (UInt32(SampleConverter.sampleRate), UInt32(samples.count * 2))
        data.append(Data("RIFF".utf8)); add(36 + size); data.append(Data("WAVEfmt ".utf8))
        add(UInt32(16)); add(UInt16(1)); add(UInt16(1)); add(rate); add(rate * 2); add(UInt16(2)); add(UInt16(16))
        data.append(Data("data".utf8)); add(size)
        for sample in samples { add(Int16(max(-1, min(1, sample)) * 32767)) }
        return data
    }

    private static func form(boundary: String, wav: Data, model: SpeechModel, prompt: String?) -> Data {
        var form = Data()
        let name = model == .groqTurbo ? "whisper-large-v3-turbo" : "whisper-large-v3"
        var fields = [("model", name), ("response_format", "verbose_json"), ("temperature", "0")]
        if let prompt { fields.append(("prompt", prompt)) }
        for (name, value) in fields {
            form.append(Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"\(name)\"\r\n\r\n\(value)\r\n".utf8))
        }
        let file = "Content-Disposition: form-data; name=\"file\"; filename=\"speech.wav\"\r\nContent-Type: audio/wav"
        form.append(Data("--\(boundary)\r\n\(file)\r\n\r\n".utf8))
        form.append(wav)
        form.append(Data("\r\n--\(boundary)--\r\n".utf8))
        return form
    }

    /// Leaves out what Whisper itself doubts anyone said. For a faint sound it may guess, or repeat your own words back.
    static func text(in data: Data, isFaint: Bool = false, words: Vocabulary = Vocabulary("")) throws -> String {
        let answer = try JSONDecoder().decode(Answer.self, from: data)
        let spoken = answer.segments?.filter { segment in
            if segment.avg_logprob > -0.4 { return true }
            if isFaint || words.covers(segment.text) { return false }
            return segment.no_speech_prob < 0.6 || segment.avg_logprob > -0.5
        }.map(\.text).joined()
        let text = (spoken ?? answer.text).trimmingCharacters(in: .whitespacesAndNewlines)
        return text.contains { $0.isLetter || $0.isNumber } ? text : ""
    }

    private struct Answer: Decodable {
        struct Segment: Decodable {
            let text: String
            let no_speech_prob: Double
            let avg_logprob: Double
        }
        let text: String
        let segments: [Segment]?
    }
}
#endif
