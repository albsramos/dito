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
}
