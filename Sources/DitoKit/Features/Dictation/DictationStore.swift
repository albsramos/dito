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

    public internal(set) var phase: DictationPhase = .idle {
        didSet { if phase != oldValue { onPhaseChange?(phase) } }
    }
    public internal(set) var transcript = ""
    /// Why an online model didn't answer. The recording is still here, so you can try again.
    public internal(set) var problem: String?
    /// The model on this Mac that took over from a provider, for this dictation only.
    public internal(set) var helper: SpeechModel?
    var doneTitle: String { phase == .finishing ? "Finishing" : problem == nil ? "Done" : "Try again" }
    /// Started from Dito's own window, where there's nothing to type into. The words only go to history, and the notch
    /// stays closed.
    public private(set) var isInWindow = false

    @ObservationIgnored public var onPhaseChange: ((DictationPhase) -> Void)?
    /// Called when there's no speech model yet.
    @ObservationIgnored public var onSetupNeeded: (() -> Void)?
    /// Called when macOS doesn't let Dito hear you. Settings has the button that fixes it.
    @ObservationIgnored public var onMicrophoneNeeded: (() -> Void)?

    @ObservationIgnored let recorder: any AudioRecording
    @ObservationIgnored let transcriber: any SpeechTranscribing
    @ObservationIgnored private let inserter: any TextInserting
    @ObservationIgnored let models: ModelStore
    @ObservationIgnored private let history: HistoryStore
    @ObservationIgnored private let timing: Timing
    /// Goes up with every start and cancel, so work from an older dictation can tell it's stale.
    @ObservationIgnored var session = 0
    /// Goes up each time you carry on after a pause, for the same reason.
    @ObservationIgnored var look = 0
    /// What an online model is being asked during a pause.
    @ObservationIgnored var asking: Task<Void, Never>?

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
        forgetAnswers()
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
        // A connection fails more often than a model on this device, so keep the recording until the words are here.
        if model.isOnline { recorder.pause() }
        let samples = model.isOnline ? recorder.samples() : recorder.stop()
        (problem, helper) = (nil, nil)
        phase = .finishing

        let text: String
        do {
            text = try await words(in: samples, with: model) { current == self.session }
        } catch {
            guard current == session else { return }
            if model.isOnline {
                problem = error.localizedDescription
                phase = .paused
                return
            }
            if error is DamagedModel, let local = model.local { models.discard(local) }
            // Better to keep the live text than to lose what was said.
            guard !transcript.isEmpty else {
                await show(.failed(message: "Couldn't transcribe that"), in: current)
                return
            }
            text = transcript
        }
        guard current == session else { return }
        if model.isOnline { _ = recorder.stop() }
        guard !text.isEmpty else {
            await show(.failed(message: "Didn't hear anything"), in: current)
            return
        }

        transcript = text
        history.add(text, voice: VoiceShape.measure(samples, rate: SampleConverter.sampleRate))
        let isCopied = isInWindow ? copyIfNotKept(text) : await inserter.insert(text) == .copied
        // Longer with a helper, because then the words are shown too.
        await show(.finished(message: isCopied ? Self.copied : "Dito."), in: current, isLong: helper != nil && !isInWindow)
    }

    /// Turns the mic off but keeps the notch open. The last words still arrive.
    public func pause() {
        guard phase == .listening else { return }
        recorder.pause()
        phase = .paused
        if let model = models.defaultModel, model.isOnline { Task { await catchUp(with: model) } }
    }

    public func resume() {
        guard phase == .paused else { return }
        do {
            try recorder.resume()
            forgetAnswers()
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
        // Once a model on this Mac has taken over, the words are already here.
        if let model = models.defaultModel, model.isOnline, helper == nil || problem != nil {
            let pause = look
            await catchUp(with: model)
            // Without an answer the notch stays open, so the recording isn't lost.
            guard problem == nil, pause == look else { return }
        }
        let isCopied = await close()
        if isCopied, phase == .idle { await show(.finished(message: Self.copied), in: session) }
    }

    private static let copied = Device.copiedMessage

    /// True if the words are on the clipboard.
    private func close() async -> Bool {
        guard phase == .paused, let model = models.defaultModel else { return false }
        let live = transcript
        session += 1
        let samples = recorder.stop()
        phase = .idle
        // An online model has just been asked, in `putAway`.
        let final = model.isOnline ? live : (try? await transcriber.transcribe(samples, with: model)) ?? ""
        let text = final.isEmpty ? live : final
        guard !text.isEmpty else { return false }
        history.add(text, voice: VoiceShape.measure(samples, rate: SampleConverter.sampleRate))
        return copyIfNotKept(text)
    }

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
        (problem, helper) = (nil, nil)
        phase = .idle
    }

    private func previews(with model: SpeechChoice, in current: Int) async {
        await transcriber.beginRecording()
        // Every look at the words would be another request.
        guard !model.isOnline else { return }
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

    private func show(_ message: DictationPhase, in current: Int, isLong: Bool = false) async {
        phase = message
        try? await Task.sleep(for: isLong ? timing.message * 3 : timing.message)
        if current == session, phase == message { phase = .idle }
    }
}
