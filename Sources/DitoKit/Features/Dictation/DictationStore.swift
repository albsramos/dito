import Foundation
import Observation

/// Runs one dictation from the first glow to the final text.
@MainActor
@Observable
public final class DictationStore {
    public struct Timing: Sendable {
        var wake = Duration.milliseconds(420)
        var preview = Duration.milliseconds(350)
        var message = Duration.milliseconds(1700)
        public init() {}
        init(wake: Duration, preview: Duration, message: Duration) {
            (self.wake, self.preview, self.message) = (wake, preview, message)
        }
    }

    public private(set) var phase: DictationPhase = .idle {
        didSet { if phase != oldValue { onPhaseChange?(phase) } }
    }
    public private(set) var transcript = ""
    public var mode: DictationMode = .dictate

    @ObservationIgnored public var onPhaseChange: ((DictationPhase) -> Void)?
    /// Called when there's no speech model yet.
    @ObservationIgnored public var onSetupNeeded: (() -> Void)?

    @ObservationIgnored private let recorder: any AudioRecording
    @ObservationIgnored private let transcriber: any SpeechTranscribing
    @ObservationIgnored private let inserter: any TextInserting
    @ObservationIgnored private let models: ModelStore
    @ObservationIgnored private let history: HistoryStore
    @ObservationIgnored private let timing: Timing
    /// Goes up with every start and cancel, so work from an older dictation can tell it's stale.
    @ObservationIgnored private var session = 0

    public init(
        recorder: any AudioRecording, transcriber: any SpeechTranscribing, inserter: any TextInserting,
        models: ModelStore, history: HistoryStore, timing: Timing = Timing()
    ) {
        self.recorder = recorder
        self.transcriber = transcriber
        self.inserter = inserter
        self.models = models
        self.history = history
        self.timing = timing
    }

    public var level: Float { recorder.level }

    /// The shortcut: starts, or finishes if you're already talking.
    public func toggle() async {
        if phase.isRecording {
            await finish()
        } else if phase != .finishing {
            await start()
        }
    }

    public func start() async {
        guard !phase.isRecording, phase != .finishing else { return }
        guard let model = models.defaultModel else {
            onSetupNeeded?()
            return
        }
        session += 1
        let current = session
        inserter.rememberTarget()
        guard await recorder.requestPermission() else {
            if current == session {
                await show(.failed(message: "Allow the microphone in System Settings"), in: current)
            }
            return
        }
        guard current == session else { return }

        transcript = ""
        do {
            try recorder.start()
        } catch {
            await show(.failed(message: error.localizedDescription), in: current)
            return
        }
        phase = .waking
        Task { await previews(with: model, in: current) }
        try? await Task.sleep(for: timing.wake)
        if current == session, phase == .waking { phase = .listening }
    }

    public func finish() async {
        guard phase.isRecording, let model = models.defaultModel else { return }
        let current = session
        let mode = mode
        let samples = recorder.stop()
        phase = .finishing

        let text: String
        do {
            text = try await transcriber.transcribe(samples, with: model)
        } catch {
            guard current == session else { return }
            // Better to keep the live text than to lose what was said.
            guard !transcript.isEmpty else {
                await show(.failed(message: "Couldn't transcribe that"), in: current)
                return
            }
            text = transcript
        }
        guard current == session else { return }
        guard !text.isEmpty else {
            await show(.failed(message: "Didn't hear anything"), in: current)
            return
        }

        transcript = text
        history.add(text, mode: mode)
        let isCopied = mode.isTyped ? await inserter.insert(text) == .copied : false
        await show(.finished(message: isCopied ? "Copied. Press ⌘V to paste" : "Dito."), in: current)
    }

    /// Stops without saving or typing anything.
    public func cancel() {
        guard phase != .idle else { return }
        session += 1
        _ = recorder.stop()
        transcript = ""
        phase = .idle
    }

    private func previews(with model: SpeechModel, in current: Int) async {
        await transcriber.beginRecording()
        var transcribed = 0
        while current == session, phase.isRecording {
            let samples = recorder.samples()
            if samples.count - transcribed >= SampleConverter.sampleRate / 3 {
                transcribed = samples.count
                let text = try? await transcriber.transcribe(samples, with: model)
                if let text, !text.isEmpty, current == session, phase.isRecording { transcript = text }
            }
            try? await Task.sleep(for: timing.preview)
        }
    }

    private func show(_ message: DictationPhase, in current: Int) async {
        phase = message
        try? await Task.sleep(for: timing.message)
        if current == session, phase == message { phase = .idle }
    }
}
