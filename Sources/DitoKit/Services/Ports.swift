import Foundation

// What the stores need from the outside world. Tests swap in fakes.

/// Turns 16 kHz mono samples into text.
public protocol SpeechTranscribing: Sendable {
    /// Loads the model into memory. Never uses the network.
    func prepare(_ model: SpeechModel) async throws
    /// Forgets the previous recording.
    func beginRecording() async
    /// Transcribes everything recorded so far. Call it again as the recording grows.
    func transcribe(_ samples: [Float], with model: SpeechModel) async throws -> String
}

public protocol SpeechModelManaging: Sendable {
    func isInstalled(_ model: SpeechModel) -> Bool
    func isSupported(_ model: SpeechModel) -> Bool
    /// Goes online. Only this and `UpdateChecking` do.
    func download(_ model: SpeechModel, onProgress: @escaping @Sendable (ModelDownload) -> Void) async throws
    func remove(_ model: SpeechModel) throws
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
