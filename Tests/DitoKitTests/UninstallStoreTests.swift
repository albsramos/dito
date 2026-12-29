import Foundation
import Testing
@testable import DitoKit

@MainActor
struct UninstallStoreTests {
    private let remover = FakeRemover()
    private let history = HistoryStore(file: temporaryFile(), defaults: temporaryDefaults())

    @Test func deletesEverythingThenFinishes() {
        history.add("secret", mode: .dictate)
        let models = ModelStore(manager: FakeModelManager(installed: [.parakeetV2]), defaults: temporaryDefaults())
        let store = UninstallStore(remover: remover, models: models, history: history)
        var isInTrash: Bool?
        store.onFinish = { isInTrash = $0 }
        store.uninstall()
        #expect(history.items.isEmpty)
        #expect(!models.isReady)
        #expect(remover.isSettingsRemoved)
        #expect(isInTrash == true)
    }

    @Test func keepsTheAppIfSomethingCannotBeDeleted() {
        let manager = FakeModelManager(installed: [.parakeetV2], isRemoveFailing: true)
        let models = ModelStore(manager: manager, defaults: temporaryDefaults())
        let store = UninstallStore(remover: remover, models: models, history: history)
        var isFinished = false
        store.onFinish = { _ in isFinished = true }
        store.uninstall()
        #expect(store.problem != nil)
        #expect(!isFinished)
        #expect(!remover.isSettingsRemoved)
    }
}
