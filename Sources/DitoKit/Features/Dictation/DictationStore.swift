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
    /// Started from Dito's own window, where there's nothing to type into. Always a note, and the notch stays closed.
    public private(set) var isInWindow = false

    @ObservationIgnored public var onPhaseChange: ((DictationPhase) -> Void)?
    /// Called when there's no speech model yet.
    @ObservationIgnored public var onSetupNeeded: (() -> Void)?
    /// Called when macOS doesn't let Dito hear you. Settings has the button that fixes it.
    @ObservationIgnored public var onMicrophoneNeeded: (() -> Void)?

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

    /// The shortcut: starts, or finishes if a dictation is already open.
    public func toggle() async {
        if phase.isActive {
            await finish()
        } else if phase != .finishing {
            await start()
        }
    }

    public func start(inWindow: Bool = false) async {
        guard !phase.isActive, phase != .finishing else { return }
        guard let model = models.defaultModel else {
            onSetupNeeded?()
            return
        }
        session += 1
        let current = session
        isInWindow = inWindow
        if !inWindow { inserter.rememberTarget() }
        guard await recorder.requestPermission() else {
            if current == session {
                onMicrophoneNeeded?()
                await show(.failed(message: "Allow the microphone first"), in: current)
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
        guard phase.isActive, let model = models.defaultModel else { return }
        let current = session
        let mode = savedMode
        let samples = recorder.stop()
        phase = .finishing

        let text: String
        do {
            text = try await transcriber.transcribe(samples, with: model)
        } catch {
            guard current == session else { return }
            if error is DamagedModel { models.discard(model) }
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
        history.add(text, mode: mode, voice: VoiceShape.measure(samples, rate: SampleConverter.sampleRate))
        let isCopied = mode.isTyped ? await inserter.insert(text) == .copied : copyIfNotKept(text)
        await show(.finished(message: isCopied ? Self.copied : "Dito."), in: current)
    }

    /// Turns the mic off but keeps the notch open. The last words still arrive.
    public func pause() {
        guard phase == .listening else { return }
        recorder.pause()
        phase = .paused
    }

    public func resume() {
        guard phase == .paused else { return }
        do {
            try recorder.resume()
            phase = .listening
        } catch {
            let place = history.isKept ? "Saved to history" : "Words copied"
            let message = transcript.isEmpty ? "Microphone lost" : "Microphone lost. \(place)"
            Task {
                _ = await close()
                // Unless another dictation has started in the meantime.
                if phase == .idle { await show(.failed(message: message), in: session) }
            }
        }
    }

    public func copy() { inserter.copy(transcript) }

    /// Closes a paused dictation without typing it. The words go to history, so a stray click loses nothing.
    /// With history off, they go to the clipboard.
    public func putAway() async {
        let isCopied = await close()
        if isCopied, phase == .idle { await show(.finished(message: Self.copied), in: session) }
    }

    private static let copied = Device.copiedMessage

    /// True if the words are on the clipboard.
    private func close() async -> Bool {
        guard phase == .paused, let model = models.defaultModel else { return false }
        let live = transcript
        let mode = savedMode
        session += 1
        let samples = recorder.stop()
        phase = .idle
        let final = (try? await transcriber.transcribe(samples, with: model)) ?? ""
        let text = final.isEmpty ? live : final
        guard !text.isEmpty else { return false }
        history.add(text, mode: mode, voice: VoiceShape.measure(samples, rate: SampleConverter.sampleRate))
        return copyIfNotKept(text)
    }

    private var savedMode: DictationMode { isInWindow ? .note : mode }

    private func copyIfNotKept(_ text: String) -> Bool {
        guard !history.isKept else { return false }
        inserter.copy(text)
        return true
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
        // Keeps going while paused, to catch up with the last words.
        while current == session, phase.isActive {
            let samples = recorder.samples()
            let fresh = samples.count - transcribed
            if fresh >= SampleConverter.sampleRate / 3 || (phase == .paused && fresh > 0) {
                transcribed = samples.count
                let text = try? await transcriber.transcribe(samples, with: model)
                if let text, !text.isEmpty, current == session, phase.isActive { transcript = text }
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
