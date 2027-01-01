import Foundation

// What the stores need from the outside world. Tests swap in fakes.

/// Turns 16 kHz mono samples into text.
public protocol SpeechTranscribing: Sendable {
    /// Loads the model into memory. Never uses the network.
    func prepare(_ model: SpeechChoice) async throws
    /// Forgets the previous recording.
    func beginRecording() async
    /// Transcribes everything recorded so far. Call it again as the recording grows.
    /// Goes online only with a model that `isOnline`.
    func transcribe(_ samples: [Float], with model: SpeechChoice) async throws -> String
}

public protocol SpeechModelManaging: Sendable {
    func isInstalled(_ model: SpeechModel) -> Bool
    func isSupported(_ model: SpeechModel) -> Bool
    /// Goes online. So do `ProviderManaging.connect`, `UpdateChecking`, and transcribing with an online model. Nothing else does.
    func download(_ model: SpeechModel, onProgress: @escaping @Sendable (ModelDownload) -> Void) async throws
    /// Does nothing if the model isn't there.
    func remove(_ model: SpeechModel) throws
}

/// The companies and servers you connected with your own keys.
public protocol ProviderManaging: Sendable {
    /// Your own server, if you added one.
    var endpoint: CustomEndpoint? { get }
    func isConnected(_ provider: Provider) -> Bool
    /// Goes online to check the key, without any audio, then saves it. `endpoint` is only for a custom server.
    func connect(_ provider: Provider, key: String, endpoint: CustomEndpoint?) async throws
    /// Forgets the key. Does nothing if there is none.
    func disconnect(_ provider: Provider) throws
}

/// For the iPhone, where every model runs on the phone.
struct NoProviders: ProviderManaging {
    var endpoint: CustomEndpoint? { nil }
    func isConnected(_ provider: Provider) -> Bool { false }
    func connect(_ provider: Provider, key: String, endpoint: CustomEndpoint?) async throws { throw CocoaError(.featureUnsupported) }
    func disconnect(_ provider: Provider) throws {}
}

/// The model's files aren't the ones Dito knows, so it won't load them.
public struct DamagedModel: LocalizedError {
    public init() {}
    public var errorDescription: String? { "Its files aren't the ones Dito expects." }
}

public protocol PermissionManaging: Sendable {
    func status(of permission: Permission) -> Permission.Status
    /// Shows macOS's question if it hasn't been asked, or opens the right page of System Settings.
    @MainActor func request(_ permission: Permission) async
}

public protocol AppRemoving {
    /// Settings, caches and anything else Dito keeps besides history and models.
    func removeSettings()
    /// False if macOS doesn't allow it.
    func moveToTrash() -> Bool
}

public protocol UpdateChecking: Sendable {
    /// Goes online, so call it only when the user asks. Nil if nothing has been released.
    func newestVersion() async throws -> AppVersion?
}

public protocol AudioRecording: AnyObject {
    /// Loudness of the last few milliseconds, from 0 to 1.
    var level: Float { get }
    func requestPermission() async -> Bool
    func start() throws
    /// Turns the mic off and keeps the recording, so `resume` can add to it.
    func pause()
    func resume() throws
    func samples() -> [Float]
    /// Turns the mic off and returns the whole recording.
    func stop() -> [Float]
}

public enum InsertionResult: Equatable, Sendable {
    case typed
    /// Dito isn't allowed to type, or the app has closed. The text is on the clipboard instead.
    case copied
}

@MainActor
public protocol TextInserting: AnyObject {
    /// Call when a dictation starts, to come back to the same place at the end.
    func rememberTarget()
    func insert(_ text: String) async -> InsertionResult
    func copy(_ text: String)
}
