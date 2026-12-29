import Foundation
@testable import DitoKit

final class FakeRecorder: AudioRecording {
    var isAllowed = true
    var isResumeFailing = false
    var recorded = [Float](repeating: 0.1, count: 16_000)
    private(set) var isRunning = false
    var level: Float { isRunning ? 0.7 : 0 }

    func requestPermission() async -> Bool { isAllowed }
    func start() throws { isRunning = true }
    func pause() { isRunning = false }
    func resume() throws {
        if isResumeFailing { throw MicRecorder.Failure.noMicrophone }
        isRunning = true
    }
    func samples() -> [Float] { recorded }
    func stop() -> [Float] {
        isRunning = false
        return recorded
    }
}

actor FakeTranscriber: SpeechTranscribing {
    var result: Result<String, Error>
    init(_ result: Result<String, Error>) { self.result = result }
    func set(_ result: Result<String, Error>) { self.result = result }
    func prepare(_ model: SpeechModel) async throws {}
    func beginRecording() async {}
    func transcribe(_ samples: [Float], with model: SpeechModel) async throws -> String { try result.get() }
}

@MainActor
final class FakeInserter: TextInserting {
    var result = InsertionResult.typed
    private(set) var inserted: [String] = []
    private(set) var rememberedTargets = 0
    func rememberTarget() { rememberedTargets += 1 }
    func insert(_ text: String) async -> InsertionResult {
        inserted.append(text)
        return result
    }
    private(set) var copied: [String] = []
    func copy(_ text: String) { copied.append(text) }
}

struct FakeModelManager: SpeechModelManaging {
    var installed: Set<SpeechModel> = []
    var isFailing = false
    var steps: [ModelDownload] = []
    var duration = Duration.zero
    func isInstalled(_ model: SpeechModel) -> Bool { installed.contains(model) }
    func isSupported(_ model: SpeechModel) -> Bool { true }
    func download(_ model: SpeechModel, onProgress: @escaping @Sendable (ModelDownload) -> Void) async throws {
        steps.forEach(onProgress)
        try await Task.sleep(for: duration)
        if isFailing { throw URLError(.notConnectedToInternet) }
    }
    func remove(_ model: SpeechModel) throws {}
}

func temporaryFile() -> URL {
    FileManager.default.temporaryDirectory.appending(path: "dito-\(UUID().uuidString)/history.json")
}

func temporaryDefaults() -> UserDefaults { UserDefaults(suiteName: "dito-\(UUID().uuidString)")! }
