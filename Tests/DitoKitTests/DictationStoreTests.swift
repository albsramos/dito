import Foundation
import Testing
@testable import DitoKit

@MainActor
struct DictationStoreTests {
    let recorder = FakeRecorder()
    let transcriber = FakeTranscriber(.success("hello there"))
    let inserter = FakeInserter()
    let history = HistoryStore(file: temporaryFile())

    private func makeStore(installed: Set<SpeechModel> = [.parakeetV2]) -> DictationStore {
        DictationStore(
            recorder: recorder, transcriber: transcriber, inserter: inserter,
            models: ModelStore(manager: FakeModelManager(installed: installed), defaults: temporaryDefaults()),
            history: history, timing: .init(wake: .milliseconds(5), preview: .milliseconds(5), message: .milliseconds(5)))
    }

    @Test func goesThroughEveryPhaseAndTypes() async {
        let store = makeStore()
        var phases: [DictationPhase] = []
        store.onPhaseChange = { phases.append($0) }
        await store.toggle()
        await store.toggle()
        #expect(phases == [.waking, .listening, .finishing, .finished(message: "Dito."), .idle])
        #expect(inserter.inserted == ["hello there"])
        #expect(inserter.rememberedTargets == 1)
        #expect(history.items.map(\.text) == ["hello there"])
        #expect(!recorder.isRunning)
    }

    @Test func notesAreSavedButNotTyped() async {
        let store = makeStore()
        store.mode = .note
        await store.start()
        await store.finish()
        #expect(inserter.inserted.isEmpty)
        #expect(history.items.map(\.mode) == [.note])
    }

    @Test func showsWordsWhileTalking() async throws {
        let store = makeStore()
        await store.start()
        try await Task.sleep(for: .milliseconds(100))
        #expect(store.transcript == "hello there")
        store.cancel()
    }

    @Test func cancelSavesNothing() async {
        let store = makeStore()
        await store.start()
        store.cancel()
        #expect(store.phase == .idle)
        #expect(history.items.isEmpty)
        #expect(inserter.inserted.isEmpty)
        #expect(!recorder.isRunning)
    }

    @Test func saysSoWhenItCanOnlyCopy() async {
        inserter.result = .copied
        let store = makeStore()
        var phases: [DictationPhase] = []
        store.onPhaseChange = { phases.append($0) }
        await store.start()
        await store.finish()
        #expect(phases.contains(.finished(message: "Copied. Press ⌘V to paste")))
    }

    @Test func keepsTheLiveWordsIfTheLastPassFails() async throws {
        let store = makeStore()
        await store.start()
        try await Task.sleep(for: .milliseconds(100))
        await transcriber.set(.failure(URLError(.unknown)))
        await store.finish()
        #expect(history.items.map(\.text) == ["hello there"])
    }

    @Test func silenceIsNotSaved() async {
        await transcriber.set(.success(""))
        let store = makeStore()
        await store.start()
        await store.finish()
        #expect(history.items.isEmpty)
        #expect(store.phase == .idle)
    }

    @Test func opensSetupWithoutAModel() async {
        let store = makeStore(installed: [])
        var isSetupShown = false
        store.onSetupNeeded = { isSetupShown = true }
        await store.start()
        #expect(isSetupShown)
        #expect(store.phase == .idle)
    }
}
