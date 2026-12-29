import AppIntents

/// The app fills these in when it opens. The island's own process never runs them, it only draws the buttons.
@MainActor
enum TalkActions {
    static var toggle: () async throws -> Void = {}
    static var pauseOrResume: () -> Void = {}
    static var cancel: () -> Void = {}
}

/// Runs inside the app without opening it. iOS lets it use the microphone as long as the Dynamic Island shows it.
struct TalkIntent: AudioRecordingIntent, LiveActivityIntent {
    static let title: LocalizedStringResource = "Talk"
    static let description = IntentDescription("Starts a dictation, or finishes the one that's running.")

    @MainActor
    func perform() async throws -> some IntentResult {
        try await TalkActions.toggle()
        return .result()
    }
}

struct PauseIntent: AudioRecordingIntent, LiveActivityIntent {
    static let title: LocalizedStringResource = "Pause or resume"
    static let isDiscoverable = false

    @MainActor
    func perform() async throws -> some IntentResult {
        TalkActions.pauseOrResume()
        return .result()
    }
}

struct CancelIntent: AudioRecordingIntent, LiveActivityIntent {
    static let title: LocalizedStringResource = "Cancel dictation"
    static let isDiscoverable = false

    @MainActor
    func perform() async throws -> some IntentResult {
        TalkActions.cancel()
        return .result()
    }
}
