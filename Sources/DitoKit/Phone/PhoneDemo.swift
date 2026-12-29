#if os(iOS) && DEBUG
import Foundation

/// `DITO_DEMO=welcome|home|settings|talk|island|buttons` opens the app with made-up words and no microphone. CI takes its pictures with it.
extension PhoneApp {
    static var demo: PhoneApp? {
        guard let scene = ProcessInfo.processInfo.environment["DITO_DEMO"] else { return nil }
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let defaults = UserDefaults(suiteName: UUID().uuidString) ?? .standard
        let history = HistoryStore(file: folder.appending(path: "history.json"), defaults: defaults)
        history.add("Remind me to ask about the train tickets before Friday.", mode: .dictate)
        history.add("Running ten minutes late, order me a flat white if you get there first.", mode: .dictate)
        let app = PhoneApp(
            recorder: DemoRecorder(), transcriber: DemoTranscriber(), manager: DemoModels(isInstalled: scene != "welcome"),
            history: history, defaults: defaults)
        app.isSettingsOpen = scene == "settings"
        if ["talk", "island"].contains(scene) {
            Task {
                try? await Task.sleep(for: .seconds(1))
                await app.dictation.start()
            }
        }
        if scene == "buttons" {
            Task {
                // Twice, because the first time everything still has to load.
                for _ in 0..<2 {
                    try? await Task.sleep(for: .seconds(2))
                    await app.dictation.start()
                    try? await Task.sleep(for: .seconds(3))
                    app.dictation.cancel()
                }
            }
        }
        return app
    }
}

private final class DemoRecorder: AudioRecording {
    private var startedAt = Date()
    var level: Float { 0.55 + 0.35 * Float(sin(Date().timeIntervalSince(startedAt) * 5)) }
    func requestPermission() async -> Bool { true }
    func start() throws { startedAt = Date() }
    func pause() {}
    func resume() throws {}
    func samples() -> [Float] { [Float](repeating: 0, count: Int(Date().timeIntervalSince(startedAt) * 16_000)) }
    func stop() -> [Float] { samples() }
}

private struct DemoTranscriber: SpeechTranscribing {
    func prepare(_ model: SpeechModel) async throws {}
    func beginRecording() async {}
    func transcribe(_ samples: [Float], with model: SpeechModel) async throws -> String {
        let words = "Hey, I'm on my way now. The meeting ran over, so let's push dinner to eight and I'll bring dessert on the way home."
            .split(separator: " ")
        return words.prefix(samples.count / 4000).joined(separator: " ")
    }
}

private struct DemoModels: SpeechModelManaging {
    let isInstalled: Bool
    func isInstalled(_ model: SpeechModel) -> Bool { isInstalled && model == .parakeetV2 }
    func isSupported(_ model: SpeechModel) -> Bool { true }
    func download(_ model: SpeechModel, onProgress: @escaping @Sendable (ModelDownload) -> Void) async throws {}
    func remove(_ model: SpeechModel) throws {}
}
#endif
