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
    /// Goes up with every dictation, so a slow answer from an earlier one is ignored.
    private var session = 0
    /// No updates until then: one that arrives while the island opens by itself closes it again.
    private var quietUntil = Date.distantPast
    private var quietSeconds = 2.0
    private var flightSeconds = 1.4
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
        (activity, state, pausedAt) = (nil, TalkActivity.ContentState(), nil)
        session += 1
        guard isAway else { return beginInApp() }
        // The Action Button: iOS only lets Dito record once the island shows it, so this can't wait.
        activity = Self.request(state)
        open(title: "Dito", body: "Listening")
    }

    /// Asking iOS for the island can take a moment, which would freeze the open app just as its buttons move.
    private func beginInApp() {
        // The island doesn't open by itself here, so there's nothing to fly from.
        state.isSettled = true
        let (state, current) = (state, session)
        Task {
            let started = await Task.detached { Self.request(state) }.value
            if session == current, dictation.phase.isActive || dictation.phase == .finishing {
                activity = started
                send()
            } else {
                await started?.end(nil, dismissalPolicy: .immediate)
            }
        }
    }

    /// Fails only if Live Activities are turned off. Dictating in the open app still works then.
    private nonisolated static func request(_ state: TalkActivity.ContentState) -> Activity<TalkActivity>? {
        for old in Activity<TalkActivity>.activities { Task { await old.end(nil, dismissalPolicy: .immediate) } }
        do {
            return try Activity.request(attributes: TalkActivity(), content: ActivityContent(state: state, staleDate: nil))
        } catch {
            Logger(subsystem: "com.albsramos.dito.phone", category: "island").error("No island: \(error, privacy: .public)")
            return nil
        }
    }

    private func keepWaving() {
        wave?.cancel()
        let quiet = max(0, quietUntil.timeIntervalSinceNow)
        wave = Task { [weak self] in
            try? await Task.sleep(for: .seconds(quiet))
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

    /// The wave flies to its small place while the island shrinks.
    private func moveWave() {
        if state.flight < 1, !state.isSettled {
            state.flight = min(1, state.flight + TalkActivity.flightUpdateSeconds / flightSeconds)
        } else if quietUntil.timeIntervalSinceNow < -4 {
            // Not before the island has closed, or the long wave would come back for a moment.
            state.isSettled = true
        }
        state.time += state.slideSeconds
    }

    private func rest(_ step: TalkActivity.Step) {
        settle(step)
        send()
    }

    private func settle(_ step: TalkActivity.Step) {
        wave?.cancel()
        state.step = step
        state.isSettled = true
        state.words = Self.ending(of: dictation.transcript)
        state.level = 0
    }

    private func finish(_ step: TalkActivity.Step, words: String, after delay: Duration) {
        guard activity != nil else { return rest() }
        settle(step)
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
        if isAway { quietUntil = Date().addingTimeInterval(quietSeconds) }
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
        silence?.play()
        while UIApplication.shared.applicationState != .background { try? await Task.sleep(for: .seconds(0.2)) }
        try? await Task.sleep(for: .seconds(2))
        flightSeconds = ProcessInfo.processInfo.environment["DITO_FLIGHT"].flatMap(Double.init) ?? flightSeconds
        wave?.cancel()
        (state.time, state.flight, state.isSettled) = (0, 0, false)
        open(title: "Dito", body: "Listening")
        keepWaving()
        try? await Task.sleep(for: .seconds(10))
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
