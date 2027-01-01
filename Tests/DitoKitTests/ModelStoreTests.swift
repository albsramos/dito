import Testing
@testable import DitoKit

@MainActor
struct ModelStoreTests {
    @Test func firstDownloadBecomesTheDefault() async {
        let defaults = temporaryDefaults()
        let store = ModelStore(manager: FakeModelManager(), defaults: defaults)
        #expect(!store.isReady)
        await store.download(.parakeetV2)
        #expect(store.defaultModel == .local(.parakeetV2))
        #expect(store.downloads.isEmpty)
    }

    @Test func downloadAndUseSwitchesOnlyOnceItWorked() async {
        let store = ModelStore(manager: FakeModelManager(installed: [.parakeetV2]), defaults: temporaryDefaults())
        await store.download(.parakeetUltra, isUsedAfter: true)
        #expect(store.defaultModel == .local(.parakeetUltra))
        let failing = ModelStore(manager: FakeModelManager(installed: [.parakeetV2], isFailing: true), defaults: temporaryDefaults())
        await failing.download(.parakeetUltra, isUsedAfter: true)
        #expect(failing.defaultModel == .local(.parakeetV2))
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
        #expect(store.defaultModel == .local(.parakeetRedux))
    }

    @Test func theDefaultCannotBeRemoved() {
        let store = ModelStore(manager: FakeModelManager(installed: [.parakeetV2]), defaults: temporaryDefaults())
        store.remove(.parakeetV2)
        #expect(store.installed == [.parakeetV2])
    }

    @Test func remembersYourWords() {
        let defaults = temporaryDefaults()
        ModelStore(manager: FakeModelManager(), defaults: defaults).setWords("useEffect, pgx")
        #expect(ModelStore(manager: FakeModelManager(), defaults: defaults).words == "useEffect, pgx")
    }

    @Test func aCancelledDownloadIsForgotten() async throws {
        let store = ModelStore(manager: FakeModelManager(duration: .seconds(30)), defaults: temporaryDefaults())
        let download = Task { await store.download(.parakeetV2) }
        try await eventually { store.downloads[.parakeetV2] != nil }
        store.cancelDownload(.parakeetV2)
        await download.value
        #expect(store.downloads.isEmpty && !store.isReady && store.errorMessage == nil)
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
