import Foundation
import Testing
@testable import DitoKit

@MainActor
struct DictationStoreTests {
    let recorder = FakeRecorder()
    let transcriber = FakeTranscriber(.success("hello there"))
    let inserter = FakeInserter()
    let history = HistoryStore(file: temporaryFile(), defaults: temporaryDefaults())

    private func makeStore(installed: Set<SpeechModel> = [.parakeetV2], models: ModelStore? = nil) -> DictationStore {
        DictationStore(
            recorder: recorder, transcriber: transcriber, inserter: inserter,
            models: models ?? ModelStore(manager: FakeModelManager(installed: installed), defaults: temporaryDefaults()),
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

    @Test func talkingInTheWindowSavesANoteAndTypesNothing() async {
        let store = makeStore()
        await store.start(inWindow: true)
        #expect(store.isInWindow)
        await store.finish()
        #expect(inserter.inserted.isEmpty && inserter.rememberedTargets == 0)
        #expect(history.items.map(\.mode) == [.note])
        #expect(history.items.first?.voice?.isEmpty == false)
        // The next one from the shortcut types again.
        await store.start()
        #expect(!store.isInWindow && store.mode == .dictate)
        store.cancel()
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

    @Test func pausingKeepsTheNotchOpenAndResumes() async {
        let store = makeStore()
        await store.start()
        store.pause()
        #expect(store.phase == .paused)
        #expect(!recorder.isRunning)
        store.resume()
        #expect(store.phase == .listening)
        #expect(recorder.isRunning)
        await store.finish()
        #expect(inserter.inserted == ["hello there"])
    }

    @Test func theLastWordsArriveAfterPausing() async throws {
        let store = makeStore()
        await store.start()
        try await eventually { store.transcript == "hello there" }
        await transcriber.set(.success("hello there again"))
        // Too short to be worth a pass while talking.
        recorder.recorded += [Float](repeating: 0.1, count: 100)
        store.pause()
        try await eventually { store.transcript == "hello there again" }
        store.copy()
        #expect(inserter.copied == ["hello there again"])
        store.cancel()
    }

    @Test func shortcutFinishesAPausedDictation() async {
        let store = makeStore()
        await store.start()
        store.pause()
        await store.toggle()
        #expect(inserter.inserted == ["hello there"])
    }

    @Test func clickingAwayWhilePausedSavesWithoutTyping() async {
        let store = makeStore()
        await store.start()
        await store.putAway()
        #expect(store.phase == .listening)
        store.pause()
        await store.putAway()
        #expect(store.phase == .idle)
        #expect(inserter.inserted.isEmpty)
        #expect(history.items.map(\.text) == ["hello there"])
    }

    @Test func withoutHistoryANoteIsCopiedInstead() async {
        history.keep(false)
        let store = makeStore()
        store.mode = .note
        await store.start()
        await store.finish()
        #expect(history.items.isEmpty)
        #expect(inserter.copied == ["hello there"])
    }

    @Test func withoutHistoryClickingAwayCopiesTheWords() async {
        history.keep(false)
        let store = makeStore()
        await store.start()
        store.pause()
        await store.putAway()
        #expect(store.phase == .idle)
        #expect(inserter.copied == ["hello there"])
    }

    @Test func aDamagedModelIsRemoved() async {
        let models = ModelStore(manager: FakeModelManager(installed: [.parakeetV2]), defaults: temporaryDefaults())
        let store = makeStore(models: models)
        await transcriber.set(.failure(DamagedModel()))
        await store.start()
        await store.finish()
        #expect(!models.isReady)
        #expect(models.errorMessage?.contains("changed") == true)
    }

    @Test func pointsToSettingsWithoutTheMicrophone() async {
        recorder.isAllowed = false
        let store = makeStore()
        var isShown = false
        store.onMicrophoneNeeded = { isShown = true }
        await store.start()
        #expect(isShown)
        #expect(store.phase == .idle)
    }

    @Test func losingTheMicWhilePausedKeepsTheWords() async throws {
        recorder.isResumeFailing = true
        let store = makeStore()
        var phases: [DictationPhase] = []
        store.onPhaseChange = { phases.append($0) }
        await store.start()
        try await eventually { !store.transcript.isEmpty }
        store.pause()
        store.resume()
        try await eventually { phases.last == .idle }
        #expect(phases.contains(.failed(message: "Microphone lost. Saved to history")))
        #expect(history.items.map(\.text) == ["hello there"])
    }
}
