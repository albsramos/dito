import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Sends recordings to the provider you connected. The audio goes from memory to the provider and is never saved here.
actor OnlineSpeechService {
    typealias Send = @Sendable (URLRequest) async throws -> (Data, URLResponse)

    private let keys: any KeyKeeping
    private let endpoint: @Sendable () -> CustomEndpoint?
    private let words: @Sendable () -> Vocabulary
    private let language: @Sendable () -> SpokenLanguage?
    private let send: Send
    /// The last recording's answer, so asking again about the same words costs nothing.
    private var last: (question: Int, task: Task<String, Error>)?

    init(
        keys: any KeyKeeping, endpoint: @escaping @Sendable () -> CustomEndpoint? = { nil },
        words: @escaping @Sendable () -> Vocabulary = { Vocabulary("") },
        language: @escaping @Sendable () -> SpokenLanguage? = { nil }, send: Send? = nil
    ) {
        self.keys = keys
        self.endpoint = endpoint
        self.words = words
        self.language = language
        self.send = send ?? Self.online
    }

    func beginRecording() { last = nil }

    func transcribe(_ samples: [Float], with model: OnlineModel) async throws -> String {
        let (words, language) = (words(), language())
        var hasher = Hasher()
        hasher.combine(samples)
        hasher.combine(model)
        hasher.combine(words.prompt)
        hasher.combine(language)
        let id = hasher.finalize()
        if let last, last.question == id { return try await last.task.value }
        let task = Task { try await text(of: samples, model: model, words: words, language: language) }
        last = (id, task)
        do {
            return try await task.value
        } catch {
            // So the next try asks again.
            if last?.question == id { last = nil }
            throw error
        }
    }

    /// Asks the provider whether it accepts a key. No audio is sent.
    func check(_ key: String?, for provider: Provider, endpoint: CustomEndpoint?) async throws {
        guard let api = provider.api(endpoint: endpoint) else { throw OnlineProblem.notConnected(provider) }
        let (data, status) = try await answer(to: api.check(key: key), from: provider)
        // A key that may only transcribe can't answer this question, but the provider knows it.
        if provider != .custom, [401, 403].contains(status), Self.isOnlyRestricted(data) { return }
        // Not every server has a list of models, and this one did answer.
        if provider == .custom, [404, 405].contains(status) { return }
        try Self.verify(status, data, from: provider)
    }

    private func text(
        of samples: [Float], model: OnlineModel, words: Vocabulary, language: SpokenLanguage?
    ) async throws -> String {
        let provider = model.provider
        guard let api = provider.api(endpoint: endpoint()) else { throw OnlineProblem.notConnected(provider) }
        let key = keys.read(provider)
        // Your own server may not need one.
        guard key != nil || provider == .custom else { throw OnlineProblem.notConnected(provider) }
        var texts: [String] = []
        for part in Recording.parts(of: samples) {
            let loudest = Recording.loudest(in: part)
            guard loudest > 0 else { continue }
            var request = api.transcription(of: Recording.wav(part), model: model.name, words: words, language: language, key: key)
            // Nothing arrives while the provider listens, and a slow server needs about half as long as you talked.
            request.timeoutInterval = URLRequest.patience + Double(part.count) / Double(Recording.sampleRate) / 2
            let (data, status) = try await answer(to: request, from: provider)
            try Self.verify(status, data, from: provider)
            guard let text = try? api.text(in: data, isFaint: loudest < 0.25, words: words) else {
                throw OnlineProblem.unreadable(provider)
            }
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.contains(where: { $0.isLetter || $0.isNumber }) { texts.append(trimmed) }
        }
        return texts.joined(separator: " ")
    }

    private func answer(to request: URLRequest, from provider: Provider, isRetry: Bool = false) async throws -> (Data, Int) {
        do {
            let (data, response) = try await send(request)
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            if status >= 500, !isRetry { return try await answer(to: request, from: provider, isRetry: true) }
            return (data, status)
        } catch let error as URLError {
            // An old connection that the provider has closed fails like this once.
            if error.code == .networkConnectionLost, !isRetry { return try await answer(to: request, from: provider, isRetry: true) }
            throw OnlineProblem.unreachable(provider)
        }
    }

    private static func verify(_ status: Int, _ data: Data, from provider: Provider) throws {
        switch status {
        case 200..<300: return
        // ElevenLabs says it this way when the month's credit is used up.
        case 401 where says(data, "quota_exceeded"): throw OnlineProblem.noCredit(provider)
        case 401, 403: throw OnlineProblem.refusedKey(provider)
        case 402: throw OnlineProblem.noCredit(provider)
        case 429: throw OnlineProblem.limitReached(provider)
        default: throw OnlineProblem.failed(provider, status: status)
        }
    }

    private static func isOnlyRestricted(_ data: Data) -> Bool { says(data, "permission") || says(data, "scope") }

    private static func says(_ data: Data, _ word: String) -> Bool { String(decoding: data, as: UTF8.self).lowercased().contains(word) }

    /// Ephemeral, so no cookies or cache are kept.
    private static let session = URLSession(configuration: .ephemeral, delegate: StayPut(), delegateQueue: nil)
    private static let online: Send = { try await session.data(for: $0) }
}

/// A provider can't pass your recording or key on to another address.
private final class StayPut: NSObject, URLSessionTaskDelegate {
    func urlSession(
        _ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest, completionHandler: @escaping @Sendable (URLRequest?) -> Void
    ) { completionHandler(nil) }
}
