import Foundation
@testable import DitoKit

final class FakeRecorder: AudioRecording {
    var isAllowed = true
    var isResumeFailing = false
    var recorded = [Float](repeating: 0.1, count: 16_000)
    private(set) var isRunning = false
    var level: Float { isRunning ? 0.7 : 0 }

    func requestPermission() async -> Bool { isAllowed }
    private(set) var isStopped = false
    func start() throws { (isRunning, isStopped) = (true, false) }
    func pause() { isRunning = false }
    func resume() throws {
        if isResumeFailing { throw MicRecorder.Failure.noMicrophone }
        isRunning = true
    }
    func samples() -> [Float] { recorded }
    func stop() -> [Float] {
        (isRunning, isStopped) = (false, true)
        return recorded
    }
}

actor FakeTranscriber: SpeechTranscribing {
    var result: Result<String, Error>
    /// What a model on this Mac says, if that's different.
    private var local: Result<String, Error>?
    private var hold: @Sendable () async -> Void = {}
    private(set) var asked = 0
    private(set) var askedLocal = 0
    init(_ result: Result<String, Error>, local: Result<String, Error>? = nil) { (self.result, self.local) = (result, local) }
    func set(_ result: Result<String, Error>) { self.result = result }
    /// Keeps a model on this Mac busy until this returns.
    func holdLocal(_ hold: @escaping @Sendable () async -> Void) { self.hold = hold }
    func prepare(_ model: SpeechChoice) async throws {}
    func beginRecording() async {}
    func transcribe(_ samples: [Float], with model: SpeechChoice) async throws -> String {
        if let local, !model.isOnline {
            askedLocal += 1
            await hold()
            return try local.get()
        }
        asked += 1
        return try result.get()
    }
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
    var isRemoveFailing = false
    var steps: [ModelDownload] = []
    var duration = Duration.zero
    /// Keeps the download going until this returns.
    var hold: @Sendable () async -> Void = {}
    func isInstalled(_ model: SpeechModel) -> Bool { installed.contains(model) }
    func isSupported(_ model: SpeechModel) -> Bool { true }
    func download(_ model: SpeechModel, onProgress: @escaping @Sendable (ModelDownload) -> Void) async throws {
        steps.forEach(onProgress)
        try await Task.sleep(for: duration)
        await hold()
        if isFailing { throw URLError(.notConnectedToInternet) }
    }
    func remove(_ model: SpeechModel) throws { if isRemoveFailing { throw CocoaError(.fileWriteNoPermission) } }
}

/// Remembers keys until the test ends.
final class FakeKeys: KeyKeeping, @unchecked Sendable {
    var saved: [Provider: String]
    init(_ saved: [Provider: String] = [:]) { self.saved = saved }
    func isSaved(_ provider: Provider) -> Bool { saved[provider] != nil }
    func read(_ provider: Provider) -> String? { saved[provider] }
    func save(_ key: String, for provider: Provider) throws { saved[provider] = key }
    func remove(_ provider: Provider) throws { saved[provider] = nil }
}

final class FakeProviders: ProviderManaging, @unchecked Sendable {
    var connected: Set<Provider>
    var endpoint: CustomEndpoint?
    var problem: OnlineProblem?
    init(_ connected: Set<Provider> = [], endpoint: CustomEndpoint? = nil, problem: OnlineProblem? = nil) {
        (self.connected, self.endpoint, self.problem) = (connected, endpoint, problem)
        if endpoint != nil { self.connected.insert(.custom) }
    }
    func isConnected(_ provider: Provider) -> Bool { connected.contains(provider) }
    func connect(_ provider: Provider, key: String, endpoint: CustomEndpoint?) async throws {
        if let problem { throw problem }
        connected.insert(provider)
        if provider == .custom { self.endpoint = endpoint }
    }
    func disconnect(_ provider: Provider) throws {
        connected.remove(provider)
        if provider == .custom { endpoint = nil }
    }
}

final class FakeRemover: AppRemoving {
    private(set) var isSettingsRemoved = false
    func removeSettings() { isSettingsRemoved = true }
    func moveToTrash() -> Bool { true }
}

struct FakePermissions: PermissionManaging {
    var statuses: [Permission: Permission.Status] = [:]
    func status(of permission: Permission) -> Permission.Status { statuses[permission] ?? .allowed }
    func request(_ permission: Permission) async {}
}

struct FakeUpdateChecker: UpdateChecking {
    var newest: Result<AppVersion?, URLError> = .success(nil)
    func newestVersion() async throws -> AppVersion? { try newest.get() }
}

/// Waits until something is true, for up to about five seconds. Fixed waits fail when the machine is busy.
@MainActor
func eventually(_ isTrue: () -> Bool) async throws {
    for _ in 0..<500 {
        if isTrue() { return }
        try await Task.sleep(for: .milliseconds(10))
    }
}

func temporaryFile() -> URL {
    FileManager.default.temporaryDirectory.appending(path: "dito-\(UUID().uuidString)/history.json")
}

func temporaryDefaults() -> UserDefaults { UserDefaults(suiteName: "dito-\(UUID().uuidString)")! }
