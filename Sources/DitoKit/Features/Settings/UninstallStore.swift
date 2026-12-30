import Foundation
import Observation

/// Removes Dito and everything it saved on this Mac.
@MainActor
@Observable
public final class UninstallStore {
    public private(set) var problem: String?
    /// Called once everything is gone. The value says whether the app itself is in the Trash.
    @ObservationIgnored public var onFinish: ((Bool) -> Void)?

    @ObservationIgnored private let remover: any AppRemoving
    @ObservationIgnored private let models: ModelStore
    @ObservationIgnored private let history: HistoryStore

    public init(remover: any AppRemoving, models: ModelStore, history: HistoryStore) {
        self.remover = remover
        self.models = models
        self.history = history
    }

    /// A download would put files back, and checking a key would save it.
    public var isAvailable: Bool { models.downloads.isEmpty && !models.isConnecting }

    public func uninstall() {
        guard isAvailable else { return }
        problem = nil
        do {
            try history.removeAll()
            try models.removeAll()
        } catch {
            problem = "Dito couldn't delete everything, so it's still installed. \(error.localizedDescription)"
            return
        }
        remover.removeSettings()
        onFinish?(remover.moveToTrash())
    }
}
