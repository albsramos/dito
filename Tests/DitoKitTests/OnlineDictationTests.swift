import Foundation
import Testing
@testable import DitoKit

/// Dictating with a model that runs online: few requests, and no lost recordings.
@MainActor
struct OnlineDictationTests {
    let recorder = FakeRecorder()
    let transcriber = FakeTranscriber(.success("hello there"))
    let inserter = FakeInserter()
    let history = HistoryStore(file: temporaryFile(), defaults: temporaryDefaults())
    let store: DictationStore

    init() {
        store = DictationStore(
            recorder: recorder, transcriber: transcriber, inserter: inserter,
            models: ModelStore(manager: FakeModelManager(installed: [.groqWhisper]), defaults: temporaryDefaults()),
            history: history, timing: .init(wake: .milliseconds(5), preview: .milliseconds(5), message: .milliseconds(5)))
    }

    @Test func asksOnlyAtTheEnd() async throws {
        await store.start()
        try await Task.sleep(for: .milliseconds(100))
        #expect(await transcriber.asked == 0)
        #expect(store.transcript.isEmpty)
        await store.finish()
        #expect(await transcriber.asked == 1)
        #expect(inserter.inserted == ["hello there"])
        #expect(!recorder.isRunning)
    }

    @Test func aPauseShowsTheWords() async throws {
        await store.start()
        store.pause()
        try await eventually { store.transcript == "hello there" }
        #expect(store.transcript == "hello there")
        #expect(await transcriber.asked == 1)
    }

    @Test func aFailureKeepsTheRecordingToTryAgain() async {
        await transcriber.set(.failure(GroqProblem.unreachable))
        await store.start()
        await store.finish()
        #expect(store.phase == .paused)
        #expect(store.problem == "Couldn't reach Groq")
        #expect(store.doneTitle == "Try again")
        #expect(!recorder.isRunning)
        #expect(!recorder.isStopped)
        await transcriber.set(.success("hello again"))
        await store.toggle()
        #expect(inserter.inserted == ["hello again"])
        #expect(store.problem == nil)
        #expect(recorder.isStopped)
    }

    @Test func clickingAwayAfterAFailureLosesNothing() async throws {
        await transcriber.set(.failure(GroqProblem.unreachable))
        await store.start()
        store.pause()
        await store.putAway()
        #expect(store.phase == .paused)
        #expect(!recorder.isStopped)
        await transcriber.set(.success("hello there"))
        await store.putAway()
        #expect(store.phase == .idle)
        #expect(history.items.map(\.text) == ["hello there"])
    }

    @Test func cancelForgetsTheProblem() async {
        await transcriber.set(.failure(GroqProblem.limitReached))
        await store.start()
        await store.finish()
        store.cancel()
        #expect(store.phase == .idle)
        #expect(store.problem == nil)
        #expect(history.items.isEmpty)
    }
}
