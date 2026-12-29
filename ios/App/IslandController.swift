import ActivityKit
import DitoKit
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
            state.step = .listening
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
        // Fails only if Live Activities are turned off. Dictating in the open app still works then.
        activity = try? Activity.request(attributes: TalkActivity(), content: content)
    }

    /// iOS slides from one wave to the next, so two a second look like constant movement.
    private func keepWaving() {
        wave?.cancel()
        wave = Task { [weak self] in
            while !Task.isCancelled, let self {
                state.wave = Self.shape(level: Double(dictation.level))
                state.words = Self.ending(of: dictation.transcript)
                send()
                try? await Task.sleep(for: .milliseconds(500))
            }
        }
    }

    private func rest(_ step: TalkActivity.Step) {
        wave?.cancel()
        state.step = step
        state.words = Self.ending(of: dictation.transcript)
        state.wave = Self.shape(level: 0)
        send()
    }

    private func finish(_ step: TalkActivity.Step, words: String, after delay: Duration) {
        guard activity != nil else { return rest() }
        rest(step)
        state.words = Self.ending(of: words)
        // Opens the island by itself for a moment, so you see the words without touching it.
        let isAway = UIApplication.shared.applicationState != .active
        send(alert: isAway
            ? AlertConfiguration(title: step == .done ? "Dito" : "Dito stopped", body: "\(state.words)", sound: .default)
            : nil)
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

    /// Tall in the middle and low at the ends, like Dito's light.
    static func shape(level: Double) -> [Double] {
        let count = TalkActivity.ContentState.bars
        return (0..<count).map { bar in
            let arch = sin(.pi * (Double(bar) + 0.5) / Double(count))
            return max(0.08, arch * level * .random(in: 0.35...1))
        }
    }

    /// iOS allows 4 KB per update, and only the newest words fit in the island anyway.
    static func ending(of text: String) -> String {
        guard text.count > 180 else { return text }
        let ending = text.suffix(180)
        return "…" + (ending.firstIndex(of: " ").map { ending[$0...].dropFirst() } ?? ending)
    }
}
