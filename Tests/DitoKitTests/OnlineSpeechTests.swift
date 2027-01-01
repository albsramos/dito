import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import Testing
@testable import DitoKit

/// Answers like a provider, one status after another, and remembers what it was asked.
private actor FakeServer {
    private var statuses: [Int]
    private let body: String
    private(set) var requests: [URLRequest] = []
    init(_ statuses: [Int] = [200], body: String = #"{"text":" Hello there."}"#) { (self.statuses, self.body) = (statuses, body) }

    func answer(_ request: URLRequest) throws -> (Data, URLResponse) {
        requests.append(request)
        let status = statuses.count > 1 ? statuses.removeFirst() : statuses[0]
        if status == 0 { throw URLError(.notConnectedToInternet) }
        if status == 1 { throw URLError(.networkConnectionLost) }
        return (Data(body.utf8), HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!)
    }
}

struct OnlineSpeechTests {
    private let speech = [Float](repeating: 0.1, count: 16_000)

    private func whisper(_ data: Data, isFaint: Bool = false, words: Vocabulary = Vocabulary("")) throws -> String {
        try OpenAIStyleAPI(address: URL(string: "https://a.com")!, flavour: .whisper).text(in: data, isFaint: isFaint, words: words)
    }

    private let turbo = Provider.groq.models[0]

    private func service(_ groq: FakeServer, key: String? = "gsk_test") -> OnlineSpeechService {
        OnlineSpeechService(keys: FakeKeys(key.map { [.groq: $0] } ?? [:]), words: { Vocabulary("useEffect, pgx") }, send: { try await groq.answer($0) })
    }

    @Test func sendsTheRecordingAndTheKeyToGroq() async throws {
        let groq = FakeServer()
        #expect(try await service(groq).transcribe(speech, with: turbo) == "Hello there.")
        let request = try #require(await groq.requests.first)
        #expect(request.url?.absoluteString == "https://api.groq.com/openai/v1/audio/transcriptions")
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer gsk_test")
        let body = try #require(request.httpBody)
        #expect(body.range(of: Data("whisper-large-v3-turbo\r\n".utf8)) != nil)
        #expect(body.range(of: Data("name=\"prompt\"\r\n\r\nuseEffect, pgx\r\n".utf8)) != nil)
        #expect(body.range(of: Recording.wav(speech)) != nil)
    }

    @Test func theSameRecordingIsSentOnce() async throws {
        let groq = FakeServer()
        let service = service(groq)
        async let first = service.transcribe(speech, with: turbo)
        async let second = service.transcribe(speech, with: turbo)
        _ = try await (first, second)
        #expect(await groq.requests.count == 1)
        _ = try await service.transcribe(speech + speech, with: turbo)
        #expect(await groq.requests.count == 2)
    }

    @Test func aLongRecordingGetsMoreTime() async throws {
        let groq = FakeServer()
        _ = try await service(groq).transcribe(speech, with: turbo)
        _ = try await service(groq).transcribe([Float](repeating: 0.1, count: 16_000 * 300), with: turbo)
        #expect(await groq.requests.map(\.timeoutInterval) == [20.5, 170])
    }

    @Test func roomNoiseIsNotSent() async throws {
        let groq = FakeServer()
        #expect(try await service(groq).transcribe([Float](repeating: 0.001, count: 16_000), with: turbo) == "")
        #expect(await groq.requests.isEmpty)
    }

    @Test(arguments: [
        (0, OnlineProblem.unreachable(.groq)), (401, .refusedKey(.groq)), (402, .noCredit(.groq)), (429, .limitReached(.groq)),
        (302, .failed(.groq, status: 302)), (400, .failed(.groq, status: 400)), (503, .failed(.groq, status: 503)),
    ])
    func saysWhatWentWrong(status: Int, problem: OnlineProblem) async {
        await #expect(throws: problem) { try await service(FakeServer([status])).transcribe(speech, with: turbo) }
    }

    @Test func worksWithoutAKeyOnlyOnceThereIsOne() async {
        await #expect(throws: OnlineProblem.notConnected(.groq)) { try await service(FakeServer(), key: nil).transcribe(speech, with: turbo) }
    }

    @Test(arguments: [1, 503]) func aHiccupIsTriedAgain(status: Int) async throws {
        #expect(try await service(FakeServer([status, 200])).transcribe(speech, with: turbo) == "Hello there.")
    }

    @Test func aFailedRecordingCanBeSentAgain() async throws {
        let service = service(FakeServer([429, 200]))
        await #expect(throws: OnlineProblem.limitReached(.groq)) { try await service.transcribe(speech, with: turbo) }
        #expect(try await service.transcribe(speech, with: turbo) == "Hello there.")
    }

    @Test func leavesOutWordsMadeUpForSilence() throws {
        let segments = #"{"text":" Hi. you","segments":[{"text":" Hi.","no_speech_prob":0.1,"avg_logprob":-0.1},"#
            + #"{"text":" you","no_speech_prob":0.7,"avg_logprob":-0.71}]}"#
        #expect(try whisper(Data(segments.utf8)) == " Hi.")
    }

    @Test func aLoneDotIsNotAWord() async throws {
        #expect(try await service(FakeServer(body: #"{"text":" ."}"#)).transcribe(speech, with: turbo) == "")
    }

    @Test func switchingModelsAsksAgain() async throws {
        let groq = FakeServer()
        let service = service(groq)
        _ = try await service.transcribe(speech, with: turbo)
        _ = try await service.transcribe(speech, with: Provider.groq.models[1])
        let bodies = await groq.requests.compactMap(\.httpBody)
        #expect(bodies.count == 2)
        #expect(bodies.last?.range(of: Data("whisper-large-v3\r\n".utf8)) != nil)
    }

    @Test func leavesOutYourWordsRepeatedForNoise() throws {
        func answer(_ text: String, sureness: Double) -> Data {
            Data(#"{"text":"\#(text)","segments":[{"text":"\#(text)","no_speech_prob":0,"avg_logprob":\#(sureness)}]}"#.utf8)
        }
        let words = Vocabulary("TypeScript, React, Next.js")
        #expect(try whisper(answer("TypeScript, React, Next.", sureness: -0.51), words: words) == "")
        #expect(try whisper(answer("React.", sureness: -0.1), isFaint: true, words: words) == "React.")
        #expect(try whisper(answer("Use React here.", sureness: -0.51), words: words) == "Use React here.")
        #expect(try whisper(answer("and so on.", sureness: -0.79), isFaint: true) == "")
    }

    @Test func readsWordsBetweenCommasAndLines() {
        #expect(Vocabulary(" useEffect,Claude Code \n\n, pgx, pgx").words == ["useEffect", "Claude Code", "pgx"])
        #expect(Vocabulary(" , \n").prompt == nil)
        let long = Vocabulary((0..<200).map { "word\($0)" }.joined(separator: ","))
        #expect(long.used.count < 200 && long.used.first == "word0")
        #expect(long.prompt!.utf8.count <= Vocabulary.limit)
    }

    @Test func cutsLongRecordingsWhereItIsQuietAndLosesNothing() {
        var samples = (0..<100_000).map { Float($0 % 7) / 7 + 0.1 }
        for place in 38_500..<40_000 { samples[place] = 0 }
        let parts = Recording.parts(of: samples, longest: 40_000)
        #expect(parts.flatMap { $0 } == samples)
        #expect(parts.allSatisfy { $0.count <= 40_000 })
        #expect(parts[0].last == 0 && parts[1].first == 0)
    }

    @Test func theLongestPartFitsTheFreePlan() {
        #expect(44 + Recording.longestPart * 2 < 25_000_000)
    }

    @Test func writesAWavTheMacCanRead() throws {
        let file = temporaryFile().deletingPathExtension().appendingPathExtension("wav")
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Recording.wav(speech).write(to: file)
        #expect(abs(try SampleConverter.samples(fromFile: file).count - speech.count) < 200)
    }
}
