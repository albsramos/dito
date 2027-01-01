import Foundation
import Observation

/// The shortcut that starts and finishes a dictation.
@MainActor
@Observable
public final class ShortcutStore {
    public private(set) var shortcut: Shortcut
    public private(set) var isRecording = false
    public private(set) var problem: String?

    /// Claims a shortcut from macOS, replacing the last one. Returns false if it's taken.
    @ObservationIgnored public var register: ((Shortcut) -> Bool)?
    /// Lets go of the shortcut, so pressing it while recording a new one doesn't start a dictation.
    @ObservationIgnored public var unregister: (() -> Void)?
    /// What else a shortcut needs before it works well.
    @ObservationIgnored public var advice: ((Shortcut) -> String?)?
    @ObservationIgnored private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        shortcut = defaults.data(forKey: "shortcut")
            .flatMap { try? JSONDecoder().decode(Shortcut.self, from: $0) } ?? .optionSpace
    }

    /// What to say under the keys.
    var caption: String {
        problem ?? advice?(shortcut) ?? "Click the keys to change them. The fn key works too. Esc cancels."
    }

    public func activate() {
        if register?(shortcut) == false { problem = "Another app is using \(shortcut.title). Pick a different shortcut." }
    }

    public func beginRecording() {
        problem = nil
        isRecording = true
        unregister?()
    }

    public func cancelRecording() {
        guard isRecording else { return }
        isRecording = false
        activate()
    }

    public func record(_ candidate: Shortcut) {
        guard isRecording else { return }
        guard candidate.isUsable else {
            problem = "Add Control, Option or Command, so the key still works for typing."
            return
        }
        isRecording = false
        guard register?(candidate) != false else {
            activate()
            problem = "\(candidate.title) is already used by macOS or another app."
            return
        }
        problem = nil
        shortcut = candidate
        defaults.set(try? JSONEncoder().encode(candidate), forKey: "shortcut")
    }
}
