#if os(iOS)
import AVFoundation
import Observation
import UIKit

/// Wires the iPhone app together, like `AppDelegate` on the Mac.
@MainActor
@Observable
public final class PhoneApp {
    #if DEBUG
    public static let shared = demo ?? PhoneApp()
    #else
    public static let shared = PhoneApp()
    #endif

    public let dictation: DictationStore
    /// Called at every step, for the Dynamic Island.
    @ObservationIgnored public var onPhaseChange: ((DictationPhase) -> Void)?

    let models: ModelStore
    let history: HistoryStore
    var isSettingsOpen = false
    /// True for a moment after copying words that were waiting for Dito to open.
    private(set) var isCopiedShown = false

    @ObservationIgnored private let clipboard = PhoneClipboard()
    @ObservationIgnored private let transcriber: any SpeechTranscribing
    @ObservationIgnored private var observers: [any NSObjectProtocol] = []

    init(
        recorder: any AudioRecording = MicRecorder(), transcriber: any SpeechTranscribing = FluidSpeechService(),
        manager: any SpeechModelManaging = FluidModelManager(), history: HistoryStore? = nil,
        defaults: UserDefaults = .standard
    ) {
        PhoneBackup.exclude()
        self.transcriber = transcriber
        let history = history ?? HistoryStore()
        self.history = history
        models = ModelStore(manager: manager, defaults: defaults)
        dictation = DictationStore(
            recorder: recorder, transcriber: transcriber, inserter: clipboard, models: models, history: history)
        dictation.onPhaseChange = { [weak self] in self?.onPhaseChange?($0) }
        dictation.onMicrophoneNeeded = { [weak self] in self?.isSettingsOpen = true }
        pauseWhenInterrupted()
        // Loaded ahead of time, so the first dictation doesn't wait.
        Task { await prepare() }
    }

    /// False until there's a speech model and the microphone is allowed. Only the open app can fix either.
    public var isReady: Bool { models.isReady && AVCaptureDevice.authorizationStatus(for: .audio) == .authorized }

    public func becameActive() {
        history.removeExpired()
        guard clipboard.copyWaiting() else { return }
        isCopiedShown = true
        Task {
            try? await Task.sleep(for: .seconds(2))
            isCopiedShown = false
        }
    }

    func copy(_ text: String) { clipboard.copy(text) }

    func prepare() async {
        guard let model = models.defaultModel else { return }
        do {
            try await transcriber.prepare(model)
        } catch is DamagedModel {
            if let local = model.local { models.discard(local) }
        } catch {
            // The next dictation tries again and says what went wrong.
        }
    }

    /// A phone call or unplugged headphones stop the mic, so show that instead of listening to nothing.
    private func pauseWhenInterrupted() {
        let center = NotificationCenter.default
        observers = [
            center.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { [weak self] note in
                let type = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
                guard type == AVAudioSession.InterruptionType.began.rawValue else { return }
                MainActor.assumeIsolated { self?.dictation.pause() }
            },
            center.addObserver(forName: AVAudioSession.routeChangeNotification, object: nil, queue: .main) { [weak self] note in
                let reason = note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt
                guard reason == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue else { return }
                MainActor.assumeIsolated { self?.dictation.pause() }
            },
        ]
    }
}
#endif
