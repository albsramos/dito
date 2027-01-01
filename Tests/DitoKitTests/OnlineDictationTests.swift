import Foundation
import Testing
@testable import DitoKit

/// Dictating with a model that runs online: few requests, and no lost recordings.
@MainActor
struct OnlineDictationTests {
    let recorder = FakeRecorder()
    let transcriber = FakeTranscriber(.success("hello there"), local: .success("hello here"))
    let inserter = FakeInserter()
    let history = HistoryStore(file: temporaryFile(), defaults: temporaryDefaults())
    let models: ModelStore
    let store: DictationStore

    init() {
        models = ModelStore(
            manager: FakeModelManager(installed: [.parakeetV2]), providers: FakeProviders([.groq]), defaults: temporaryDefaults())
        models.use(.online(Provider.groq.models[0]))
        store = DictationStore(
            recorder: recorder, transcriber: transcriber, inserter: inserter,
            models: models, history: history, timing: .init(wake: .milliseconds(5), preview: .milliseconds(5), message: .milliseconds(5)))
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
        await transcriber.set(.failure(OnlineProblem.unreachable(.groq)))
        await store.start()
        await store.finish()
        #expect(store.phase == .paused)
        // A model on this Mac is only asked if you turned that on.
        #expect(await transcriber.askedLocal == 0)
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
        await transcriber.set(.failure(OnlineProblem.unreachable(.groq)))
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

    @Test func losingTheMicLosesNothing() async throws {
        recorder.isResumeFailing = true
        await transcriber.set(.failure(OnlineProblem.unreachable(.groq)))
        await store.start()
        store.pause()
        store.resume()
        try await eventually { store.problem != nil }
        #expect(store.phase == .paused && !recorder.isStopped)
        await transcriber.set(.success("hello there"))
        store.resume()
        try await eventually { !history.items.isEmpty }
        #expect(history.items.map(\.text) == ["hello there"])
    }

    @Test func cancelForgetsTheProblem() async {
        await transcriber.set(.failure(OnlineProblem.limitReached(.groq)))
        await store.start()
        await store.finish()
        store.cancel()
        #expect(store.phase == .idle)
        #expect(store.problem == nil)
        #expect(history.items.isEmpty)
    }

    @Test func aModelHereFinishesIfYouAllowIt() async {
        models.setFallback(true)
        await transcriber.set(.failure(OnlineProblem.unreachable(.groq)))
        await store.start()
        await store.finish()
        #expect(inserter.inserted == ["hello here"])
        #expect(history.items.map(\.text) == ["hello here"])
        #expect(store.helper == .parakeetV2 && store.problem == nil)
        #expect(recorder.isStopped)
        // Groq is asked first again next time.
        await transcriber.set(.success("hello there"))
        await store.start()
        #expect(store.helper == nil)
        await store.finish()
        #expect(inserter.inserted == ["hello here", "hello there"])
    }

    @Test func groqCanBeAskedAgainWhileAModelHereWorks() async throws {
        models.setFallback(true)
        let (gate, opener) = AsyncStream.makeStream(of: Void.self)
        await transcriber.holdLocal { for await _ in gate {} }
        await transcriber.set(.failure(OnlineProblem.unreachable(.groq)))
        await store.start()
        let finish = Task { await store.finish() }
        try await eventually { store.helper != nil }
        #expect(store.notice == "Couldn't reach Groq. Finishing on this \(Device.name)…")
        await transcriber.set(.success("hello there"))
        await store.retryOnline()
        opener.finish()
        await finish.value
        #expect(inserter.inserted == ["hello there"])
        #expect(history.items.count == 1)
    }

    @Test func aPauseAlsoFallsBack() async throws {
        models.setFallback(true)
        await transcriber.set(.failure(OnlineProblem.unreachable(.groq)))
        await store.start()
        store.pause()
        try await eventually { store.transcript == "hello here" }
        #expect(store.helper == .parakeetV2 && store.problem == nil)
        await store.putAway()
        #expect(history.items.map(\.text) == ["hello here"])
        #expect(await transcriber.asked == 1)
    }

    @Test func carryingOnForgetsAnOldAnswer() async throws {
        models.setFallback(true)
        let (gate, opener) = AsyncStream.makeStream(of: Void.self)
        await transcriber.holdLocal { for await _ in gate {} }
        await transcriber.set(.failure(OnlineProblem.unreachable(.groq)))
        await store.start()
        store.pause()
        try await eventually { store.helper != nil }
        store.resume()
        opener.finish()
        try await Task.sleep(for: .milliseconds(50))
        #expect(store.phase == .listening && store.transcript.isEmpty && store.helper == nil && store.problem == nil)
    }
}
