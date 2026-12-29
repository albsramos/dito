import Foundation
import Observation

/// What macOS allows Dito to do right now.
@MainActor
@Observable
public final class PermissionStore {
    public private(set) var statuses: [Permission: Permission.Status] = [:]
    @ObservationIgnored private let manager: any PermissionManaging

    public init(manager: any PermissionManaging) {
        self.manager = manager
        refresh()
    }

    /// macOS doesn't say when a switch changes, so look again.
    public func refresh() {
        let current = Dictionary(uniqueKeysWithValues: Permission.allCases.map { ($0, manager.status(of: $0)) })
        if current != statuses { statuses = current }
    }

    public func request(_ permission: Permission) async {
        await manager.request(permission)
        refresh()
    }
}
