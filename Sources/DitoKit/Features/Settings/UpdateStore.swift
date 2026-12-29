import Foundation
import Observation

/// Looks for a newer Dito, only when you ask it to.
@MainActor
@Observable
public final class UpdateStore {
    public enum State: Equatable, Sendable {
        case idle, checking, upToDate, failed
        case available(AppVersion)
    }

    public static let download = URL(string: "https://github.com/albsramos/dito/releases/latest/download/Dito.dmg")!

    public private(set) var state = State.idle
    public let current: AppVersion
    @ObservationIgnored private let checker: any UpdateChecking

    public init(checker: any UpdateChecking, current: AppVersion) {
        self.checker = checker
        self.current = current
    }

    public func check() async {
        guard state != .checking else { return }
        state = .checking
        do {
            let newest = try await checker.newestVersion()
            state = if let newest, newest > current { .available(newest) } else { .upToDate }
        } catch {
            state = .failed
        }
    }

    /// An answer from earlier may be out of date by the next visit.
    public func forget() {
        if state != .checking { state = .idle }
    }
}
