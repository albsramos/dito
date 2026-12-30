import Testing
@testable import DitoKit

@MainActor
struct ModelStoreTests {
    @Test func firstDownloadBecomesTheDefault() async {
        let defaults = temporaryDefaults()
        let store = ModelStore(manager: FakeModelManager(), defaults: defaults)
        #expect(!store.isReady)
        await store.download(.parakeetV2)
        #expect(store.defaultModel == .parakeetV2)
        #expect(store.downloads.isEmpty)
    }

    @Test func downloadAndUseSwitchesOnlyOnceItWorked() async {
        let store = ModelStore(manager: FakeModelManager(installed: [.parakeetV2]), defaults: temporaryDefaults())
        await store.download(.parakeetUltra, isUsedAfter: true)
        #expect(store.defaultModel == .parakeetUltra)
        let failing = ModelStore(manager: FakeModelManager(installed: [.parakeetV2], isFailing: true), defaults: temporaryDefaults())
        await failing.download(.parakeetUltra, isUsedAfter: true)
        #expect(failing.defaultModel == .parakeetV2)
    }

    @Test func failedDownloadExplainsItself() async {
        let store = ModelStore(manager: FakeModelManager(isFailing: true), defaults: temporaryDefaults())
        await store.download(.parakeetV2)
        #expect(!store.isReady)
        #expect(store.errorMessage?.contains("Parakeet v2") == true)
    }

    @Test func suggestionFollowsTheLanguage() {
        let store = ModelStore(manager: FakeModelManager(installed: [.parakeetV2]), defaults: temporaryDefaults())
        #expect(store.suggested == .parakeetV2)
        #expect(store.mismatch == nil)
        store.choose(.portuguese)
        #expect(store.suggested == .parakeetUltra)
        #expect(store.mismatch == "Parakeet v2 doesn't understand Portuguese. Download Parakeet Ultra to dictate in Portuguese.")
        store.choose(.japanese)
        #expect(store.suggested == .cohereNano)
    }

    @Test(arguments: SpokenLanguage.allCases)
    func everyLanguageHasAModelThatKnowsIt(language: SpokenLanguage) {
        #expect(SpeechModel.suggested(for: language).understands(language))
    }

    @Test func missingDefaultFallsBackToAnInstalledModel() {
        let defaults = temporaryDefaults()
        defaults.set("v2", forKey: "defaultModel")
        let store = ModelStore(manager: FakeModelManager(installed: [.parakeetRedux]), defaults: defaults)
        #expect(store.defaultModel == .parakeetRedux)
    }

    @Test func theDefaultCannotBeRemoved() {
        let store = ModelStore(manager: FakeModelManager(installed: [.parakeetV2]), defaults: temporaryDefaults())
        store.remove(.parakeetV2)
        #expect(store.installed == [.parakeetV2])
    }

    @Test func aWorkingKeySwitchesToGroq() async {
        let store = ModelStore(manager: FakeModelManager(installed: [.parakeetV2]), defaults: temporaryDefaults())
        await store.connect(.groqWhisper, key: " \n")
        #expect(store.defaultModel == .parakeetV2)
        await store.connect(.groqWhisper, key: "gsk_test\n")
        #expect(store.defaultModel == .groqWhisper)
        #expect(!store.isConnecting)
        store.choose(.japanese)
        #expect(store.mismatch == nil)
    }

    @Test func theOnlineModelsShareOneKey() async {
        let store = ModelStore(manager: FakeModelManager(installed: [.parakeetV2]), defaults: temporaryDefaults())
        await store.connect(.groqTurbo, key: "gsk_test")
        #expect(store.defaultModel == .groqTurbo)
        store.remove(.groqWhisper)
        #expect(store.installed.isSuperset(of: SpeechModel.online))
        store.makeDefault(.parakeetV2)
        store.remove(.groqWhisper)
        #expect(store.installed == [.parakeetV2])
    }

    @Test func remembersYourWords() {
        let defaults = temporaryDefaults()
        ModelStore(manager: FakeModelManager(), defaults: defaults).setWords("useEffect, pgx")
        #expect(ModelStore(manager: FakeModelManager(), defaults: defaults).words == "useEffect, pgx")
    }

    @Test func aRefusedKeyChangesNothing() async {
        let store = ModelStore(manager: FakeModelManager(installed: [.parakeetV2], isFailing: true), defaults: temporaryDefaults())
        await store.connect(.groqWhisper, key: "gsk_wrong")
        #expect(store.defaultModel == .parakeetV2)
        #expect(!store.installed.contains(.groqWhisper))
        #expect(store.errorMessage == "Couldn't use that key. Groq refused the key.")
    }

    @Test func downloadNeverGoesBackwards() {
        #expect(ModelDownload.downloading(0.6).advanced(to: .downloading(0.4)) == .downloading(0.6))
        #expect(ModelDownload.downloading(1).advanced(to: .preparing) == .preparing)
        #expect(ModelDownload.preparing.advanced(to: .downloading(0.5)) == .preparing)
    }

    @Test func showsWhenAModelIsBeingPrepared() async throws {
        let (gate, opener) = AsyncStream.makeStream(of: Void.self)
        let manager = FakeModelManager(steps: [.downloading(1), .preparing], hold: { for await _ in gate {} })
        let store = ModelStore(manager: manager, defaults: temporaryDefaults())
        let download = Task { await store.download(.parakeetV2) }
        try await eventually { store.downloads[.parakeetV2] == .preparing }
        #expect(store.downloads[.parakeetV2] == .preparing)
        opener.finish()
        await download.value
        #expect(store.isReady)
        #expect(store.downloads.isEmpty)
    }
}
