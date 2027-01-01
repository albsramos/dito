import Foundation
import Testing
@testable import DitoKit

/// Connecting providers, and what that changes.
@MainActor
struct ProviderStoreTests {
    private let turbo = SpeechChoice.online(Provider.groq.models[0])
    private let server = try! CustomEndpoint(address: "http://localhost:8000/v1", model: "whisper-1")

    private func makeStore(
        _ providers: FakeProviders, installed: Set<SpeechModel> = [.parakeetV2], defaults: UserDefaults = temporaryDefaults()
    ) -> ModelStore {
        ModelStore(manager: FakeModelManager(installed: installed), providers: providers, defaults: defaults)
    }

    @Test func connectingChangesNothingUntilYouPickAModel() async {
        let store = makeStore(FakeProviders())
        #expect(await !store.connect(.groq, key: " \n"))
        #expect(store.connected.isEmpty)
        #expect(await store.connect(.groq, key: "gsk_test\n"))
        #expect(store.connected == [.groq] && !store.isConnecting)
        #expect(store.defaultModel == .local(.parakeetV2))
        store.use(turbo)
        #expect(store.defaultModel == turbo)
        store.choose(.japanese)
        #expect(store.mismatch == nil)
    }

    @Test func aProviderYouNeverConnectedCannotBeUsed() {
        let store = makeStore(FakeProviders())
        store.use(turbo)
        #expect(store.defaultModel == .local(.parakeetV2))
    }

    @Test func aRefusedKeyChangesNothing() async {
        let store = makeStore(FakeProviders(problem: .refusedKey(.openAI)))
        #expect(await !store.connect(.openAI, key: "sk-wrong"))
        #expect(store.connected.isEmpty)
        #expect(store.connectProblem == "OpenAI refused the key")
    }

    @Test func theChoiceIsRemembered() {
        let (defaults, providers) = (temporaryDefaults(), FakeProviders([.groq]))
        makeStore(providers, defaults: defaults).use(turbo)
        #expect(makeStore(providers, defaults: defaults).defaultModel == turbo)
        // Without the key, a model on this Mac takes over.
        #expect(makeStore(FakeProviders(), defaults: defaults).defaultModel == .local(.parakeetV2))
    }

    @Test func aProviderIsNeverPickedForYou() {
        #expect(makeStore(FakeProviders([.groq, .openAI]), installed: []).defaultModel == nil)
        let store = makeStore(FakeProviders([.groq, .openAI]))
        store.use(turbo)
        store.disconnect(.groq)
        #expect(store.defaultModel == .local(.parakeetV2))
    }

    @Test func aServersNewModelIsUsedAtOnce() async {
        let store = makeStore(FakeProviders(endpoint: server))
        store.use(.online(server.onlineModel))
        #expect(await store.connect(.custom, key: "", address: "https://speech.example.com/v1", model: "large"))
        #expect(store.defaultModel?.id == "custom/large")
        #expect(store.endpoint?.host == "speech.example.com")
        #expect(await !store.connect(.custom, key: "", address: "http://speech.example.com/v1", model: "large"))
        #expect(store.connectProblem?.contains("https") == true)
    }

    @Test func fallbackIsOffAndNeedsAModelHere() {
        let (defaults, providers) = (temporaryDefaults(), FakeProviders([.groq]))
        let store = makeStore(providers, defaults: defaults)
        #expect(!store.isFallbackChosen && store.fallback == nil && store.spare == .parakeetV2)
        store.setFallback(true)
        #expect(store.fallback == .parakeetV2)
        store.choose(.japanese)
        #expect(store.fallback == nil)
        #expect(makeStore(providers, installed: [], defaults: defaults).fallback == nil)
    }

    @Test func removingEverythingForgetsTheKeys() throws {
        let providers = FakeProviders([.groq], endpoint: server)
        let store = makeStore(providers)
        try store.removeAll()
        #expect(providers.connected.isEmpty && store.connected.isEmpty && store.endpoint == nil && !store.isReady)
    }

    @Test func choicesAreReadBackFromTheirNames() {
        for model in SpeechModel.allCases { #expect(SpeechChoice(id: model.rawValue) == .local(model)) }
        for model in Provider.allCases.flatMap(\.models) { #expect(SpeechChoice(id: model.id) == .online(model)) }
        #expect(SpeechChoice(id: "custom/org/name")?.title == "org/name")
        #expect(SpeechChoice(id: "groq/old") == nil && SpeechChoice(id: "nothing") == nil)
    }

    @Test(arguments: [
        ("gsk_abc", Provider.groq), ("sk-proj-abc", .openAI), ("sk_abc", .elevenLabs), (String(repeating: "a1", count: 20), .deepgram),
    ])
    func recognisesKeys(key: String, provider: Provider) { #expect(Provider.owner(of: key) == provider) }

    @Test(arguments: ["sk-ant-abc", "sk-or-abc", "hello", ""])
    func doesNotGuessOtherKeys(key: String) { #expect(Provider.owner(of: key) == nil) }

    @Test(arguments: [
        "https://a.com/v1", "https://a.com/v1/", " https://a.com/v1/audio/transcriptions ", "https://a.com/v1/audio/transcriptions/",
    ])
    func addressesAreTidied(address: String) throws {
        #expect(try CustomEndpoint(address: address, model: " m ") == CustomEndpoint(address: "https://a.com/v1", model: "m"))
    }

    @Test func refusesAddressesThatAreNotSafe() {
        func problem(_ address: String, _ model: String = "m") -> CustomEndpoint.Problem? {
            do { _ = try CustomEndpoint(address: address, model: model); return nil } catch { return error as? CustomEndpoint.Problem }
        }
        #expect(problem("") == .address && problem("a.com/v1") == .address && problem("file:///tmp") == .address)
        #expect(problem("https://me:secret@a.com/v1") == .address && problem("https://a.com/v1?key=secret") == .address)
        #expect(problem("http://a.com/v1") == .notEncrypted && problem("http://localhost.a.com") == .notEncrypted)
        #expect(problem("http://localhost:8000/v1") == nil && problem("http://studio.local/v1") == nil)
        #expect(problem("https://a.com/v1", " ") == .model)
    }
}
