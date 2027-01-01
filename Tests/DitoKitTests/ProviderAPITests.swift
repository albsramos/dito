import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import Testing
@testable import DitoKit

/// What each provider is sent, and how its answer is read.
struct ProviderAPITests {
    private let wav = Data("sound".utf8)
    private let words = Vocabulary("useEffect, C++ & more, a much longer name of six words")

    private func request(_ provider: Provider, endpoint: CustomEndpoint? = nil, key: String? = "secret") throws -> (URLRequest, String) {
        let api = try #require(provider.api(endpoint: endpoint))
        let request = api.transcription(of: wav, model: "the-model", words: words, language: .portuguese, key: key)
        #expect(request.httpMethod == "POST")
        return (request, String(decoding: request.httpBody ?? Data(), as: UTF8.self))
    }

    @Test func openAIGetsYourWordsAsAList() throws {
        let (request, body) = try request(.openAI)
        #expect(request.url?.absoluteString == "https://api.openai.com/v1/audio/transcriptions")
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer secret")
        #expect(body.contains("name=\"model\"\r\n\r\nthe-model\r\n"))
        #expect(body.contains("name=\"response_format\"\r\n\r\njson\r\n"))
        #expect(body.contains("name=\"keywords[]\"\r\n\r\nuseEffect\r\n") && body.contains("name=\"keywords[]\"\r\n\r\nC++ & more\r\n"))
        #expect(body.contains("name=\"languages[]\"\r\n\r\npt\r\n"))
        #expect(body.contains("sound") && !body.contains("temperature"))
    }

    /// These would write Portuguese even if you spoke English.
    @Test(arguments: [Provider.groq, .elevenLabs, .custom])
    func theLanguageIsOnlyEverAHint(provider: Provider) throws {
        let (_, body) = try request(provider, endpoint: CustomEndpoint(address: "https://a.com", model: "m"))
        #expect(!body.contains("language"))
    }

    @Test func deepgramGetsTheRecordingByItself() throws {
        let (request, body) = try request(.deepgram)
        let url = try #require(request.url?.absoluteString)
        #expect(url.hasPrefix("https://api.deepgram.com/v1/listen?model=the-model&language=multi&smart_format=true&language_hint=pt&keyterm=useEffect"))
        #expect(url.contains("keyterm=C%2B%2B%20%26%20more"))
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Token secret")
        #expect(request.value(forHTTPHeaderField: "Content-Type") == "audio/wav")
        #expect(body == "sound")
    }

    @Test func elevenLabsGetsOnlyTheWordsItAccepts() throws {
        let (request, body) = try request(.elevenLabs)
        #expect(request.url?.absoluteString == "https://api.elevenlabs.io/v1/speech-to-text")
        #expect(request.value(forHTTPHeaderField: "xi-api-key") == "secret")
        #expect(body.contains("name=\"model_id\"\r\n\r\nthe-model\r\n"))
        #expect(body.contains("name=\"keyterms\"\r\n\r\nuseEffect\r\n") && !body.contains("six words"))
        #expect(Vocabulary("a[0], <b>, c\\d, fine").keyterms == ["fine"])
    }

    @Test func yourServerMayNotNeedAKey() throws {
        let endpoint = try CustomEndpoint(address: "http://localhost:8000/v1", model: "m")
        let (request, body) = try request(.custom, endpoint: endpoint, key: nil)
        #expect(request.url?.absoluteString == "http://localhost:8000/v1/audio/transcriptions")
        #expect(request.value(forHTTPHeaderField: "Authorization") == nil)
        #expect(body.contains("name=\"prompt\"\r\n\r\nuseEffect, C++ & more"))
        #expect(Provider.custom.api(endpoint: nil) == nil)
    }

    @Test(arguments: [
        (Provider.openAI, #"{"text":"Hi.","usage":{}}"#), (.elevenLabs, #"{"language_code":"en","text":"Hi.","words":[]}"#),
        (.custom, #"{"text":"Hi.","segments":[{"start":0}]}"#), (.groq, #"{"text":"Hi.","segments":[{"start":0}]}"#),
        (.deepgram, #"{"metadata":{},"results":{"channels":[{"alternatives":[{"transcript":"Hi.","words":[]}]}]}}"#),
    ])
    func readsTheAnswer(provider: Provider, answer: String) throws {
        let api = try #require(provider.api(endpoint: try CustomEndpoint(address: "https://a.com", model: "m")))
        #expect(try api.text(in: Data(answer.utf8), isFaint: false, words: words) == "Hi.")
    }

    private func check(_ provider: Provider, status: Int, body: String = "", keys: FakeKeys = FakeKeys()) async throws {
        let manager = ProviderManager(keys: keys, defaults: temporaryDefaults()) { request in
            // Asking about a key never sends a recording.
            #expect(request.httpMethod == "GET" && request.httpBody == nil)
            return (Data(body.utf8), HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!)
        }
        try await manager.connect(provider, key: "new", endpoint: provider == .custom ? CustomEndpoint(address: "https://a.com", model: "m") : nil)
        #expect(manager.isConnected(provider))
    }

    @Test func aKeyIsSavedOnlyIfItWorks() async throws {
        let keys = FakeKeys([.openAI: "old"])
        await #expect(throws: OnlineProblem.refusedKey(.openAI)) {
            try await check(.openAI, status: 401, body: "Incorrect API key provided", keys: keys)
        }
        #expect(keys.saved == [.openAI: "old"])
        try await check(.openAI, status: 200, keys: keys)
        #expect(keys.saved == [.openAI: "new"])
    }

    @Test func aKeyThatMayOnlyTranscribeIsFine() async throws {
        try await check(.openAI, status: 403, body: "You have insufficient permissions. Missing scopes: api.model.read")
        try await check(.elevenLabs, status: 401, body: #"{"detail":{"status":"missing_permissions"}}"#)
        try await check(.deepgram, status: 403, body: #"{"err_code":"INSUFFICIENT_PERMISSIONS"}"#)
        // A web server's own refusal says nothing about the key.
        await #expect(throws: OnlineProblem.refusedKey(.custom)) {
            try await check(.custom, status: 403, body: "You don't have permission to access this.")
        }
    }

    @Test func aServerWithoutAListOfModelsIsFine() async throws {
        try await check(.custom, status: 404)
        await #expect(throws: OnlineProblem.failed(.groq, status: 404)) { try await check(.groq, status: 404) }
    }

    @Test func aNewServerNeverGetsTheOldKey() async throws {
        let keys = FakeKeys()
        let manager = ProviderManager(keys: keys, defaults: temporaryDefaults()) { request in
            (Data(), HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
        }
        try await manager.connect(.custom, key: "first", endpoint: CustomEndpoint(address: "https://a.com", model: "m"))
        try await manager.connect(.custom, key: "", endpoint: CustomEndpoint(address: "https://b.com", model: "m"))
        #expect(keys.saved.isEmpty && manager.endpoint?.host == "b.com")
        try manager.disconnect(.custom)
        #expect(!manager.isConnected(.custom))
    }
}
