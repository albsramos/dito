import ActivityKit
import AVFoundation
import DitoKit
import OSLog
import UIKit

/// Keeps the Dynamic Island in step with the dictation.
@MainActor
final class IslandController {
    private let dictation: DictationStore
    private var activity: Activity<TalkActivity>?
    private var state = TalkActivity.ContentState()
    private var pausedAt: Date?
    private var wave: Task<Void, Never>?
    /// Updates go out one after the other, so an old one can't arrive last.
    private var updates: Task<Void, Never>?
    private var backgroundTask = UIBackgroundTaskIdentifier.invalid

    init(dictation: DictationStore) { self.dictation = dictation }

    func phaseChanged(to phase: DictationPhase) {
        switch phase {
        case .waking:
            begin()
        case .listening:
            if let pausedAt { state.startedAt += Date().timeIntervalSince(pausedAt) }
            pausedAt = nil
            keepWaving()
        case .paused:
            pausedAt = Date()
            rest(.paused)
        case .finishing:
            stayAwake()
            rest(.finishing)
        case .finished:
            finish(.done, words: dictation.transcript, after: .seconds(10))
        case .failed(let message):
            finish(.failed, words: message, after: .seconds(5))
        case .idle:
            // After Done, the words stay in the island a little longer than in the app.
            if state.step != .done, state.step != .failed { end() }
        }
    }

    private func begin() {
        wave?.cancel()
        for old in Activity<TalkActivity>.activities { Task { await old.end(nil, dismissalPolicy: .immediate) } }
        (state, pausedAt) = (TalkActivity.ContentState(), nil)
        // Started in the open app, the island never opens by itself, so there's nothing to fly from.
        state.isSettled = !isAway
        // Fails only if Live Activities are turned off. Dictating in the open app still works then.
        do {
            activity = try Activity.request(attributes: TalkActivity(), content: content)
        } catch {
            activity = nil
            Logger(subsystem: "com.albsramos.dito.phone", category: "island").error("No island: \(error, privacy: .public)")
        }
        open(title: "Dito", body: "Listening")
    }

    private func keepWaving() {
        wave?.cancel()
        wave = Task { [weak self] in
            while !Task.isCancelled, let self {
                state.level = 0.3 + 0.7 * Double(dictation.level)
                state.step = .listening
                moveWave()
                state.words = Self.ending(of: dictation.transcript)
                send()
                try? await Task.sleep(for: .seconds(state.slideSeconds))
            }
        }
    }

    /// Leaves iOS time to open the island. Then the wave flies to its small place while the island shrinks.
    private func moveWave() {
        state.time += state.slideSeconds
        if state.time > 5.5 {
            state.isSettled = true
        } else if state.time > 3 {
            state.flight = min(1, state.flight + TalkActivity.flightUpdateSeconds / 1.4)
        }
    }

    private func rest(_ step: TalkActivity.Step) {
        wave?.cancel()
        state.step = step
        state.isSettled = true
        state.words = Self.ending(of: dictation.transcript)
        state.level = 0
        send()
    }

    private func finish(_ step: TalkActivity.Step, words: String, after delay: Duration) {
        guard activity != nil else { return rest() }
        rest(step)
        state.words = Self.ending(of: words)
        open(title: step == .done ? "Dito" : "Dito stopped", body: "\(state.words)")
        let finished = activity?.id
        stayAwake()
        Task {
            try? await Task.sleep(for: delay)
            // Unless another dictation has started in the meantime.
            if activity?.id == finished { end() }
        }
    }

    private func end() {
        wave?.cancel()
        let (previous, ended) = (updates, activity)
        activity = nil
        updates = Task {
            await previous?.value
            await ended?.end(nil, dismissalPolicy: .immediate)
            if activity == nil { rest() }
        }
    }

    /// Opens the island by itself for a moment, so you see the wave and the words without touching it.
    /// Silent, because a sound would end up in the recording.
    private func open(title: LocalizedStringResource, body: LocalizedStringResource) {
        send(alert: isAway ? AlertConfiguration(title: title, body: body, sound: .named("Silence.wav")) : nil)
    }

    private var isAway: Bool { UIApplication.shared.applicationState != .active }

    private func send(alert: AlertConfiguration? = nil) {
        let (previous, activity, content) = (updates, activity, content)
        updates = Task {
            await previous?.value
            await activity?.update(content, alertConfiguration: alert)
        }
    }

    private var content: ActivityContent<TalkActivity.ContentState> { ActivityContent(state: state, staleDate: nil) }

    /// With the mic off iOS would stop Dito at once. This asks for a little time to finish the words.
    private func stayAwake() {
        guard backgroundTask == .invalid else { return }
        backgroundTask = UIApplication.shared.beginBackgroundTask { [weak self] in
            MainActor.assumeIsolated { self?.rest() }
        }
    }

    private func rest() {
        guard backgroundTask != .invalid else { return }
        UIApplication.shared.endBackgroundTask(backgroundTask)
        backgroundTask = .invalid
    }

    #if DEBUG
    /// Opens the island once another app is in front, as the Action Button does. CI films it.
    func replayOpening() async {
        // The simulator has no microphone, so silence keeps Dito running in the background instead.
        try? AVAudioSession.sharedInstance().setCategory(.playback, options: .mixWithOthers)
        try? AVAudioSession.sharedInstance().setActive(true)
        let silence = Bundle.main.url(forResource: "Silence", withExtension: "wav").flatMap { try? AVAudioPlayer(contentsOf: $0) }
        silence?.numberOfLoops = -1
        let isPlaying = silence?.play() ?? false
        while UIApplication.shared.applicationState != .background { try? await Task.sleep(for: .seconds(0.2)) }
        try? await Task.sleep(for: .seconds(2))
        (state.time, state.flight, state.isSettled) = (0, 0, false)
        // Two guesses at why the island stays small: too many updates, or a silent sound.
        let isQuiet = ProcessInfo.processInfo.environment["DITO_QUIET"] != nil
        if isQuiet { wave?.cancel() }
        send(alert: AlertConfiguration(title: "Dito", body: "Listening", sound: isQuiet ? .named("Silence.wav") : .default))
        let log = Logger(subsystem: "com.albsramos.dito.phone", category: "island")
        for step in 0..<20 {
            if isQuiet, step == 8 { keepWaving() }
            log.error("away \(self.isAway), playing \(isPlaying), time \(self.state.time), flight \(self.state.flight)")
            try? await Task.sleep(for: .seconds(0.5))
        }
        silence?.stop()
    }
    #endif

    /// iOS allows 4 KB per update, and only the newest words fit in the island anyway.
    static func ending(of text: String) -> String {
        guard text.count > 180 else { return text }
        let ending = text.suffix(180)
        return "…" + (ending.firstIndex(of: " ").map { ending[$0...].dropFirst() } ?? ending)
    }
}
