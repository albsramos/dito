import Foundation

/// How long notes are kept before Dito deletes them.
public enum HistoryLifetime: String, CaseIterable, Identifiable, Sendable {
    case forever, month, week, day

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .forever: "Never"
        case .month: "After 30 days"
        case .week: "After 7 days"
        case .day: "After 1 day"
        }
    }

    public var duration: TimeInterval? {
        let day = 86_400.0
        return switch self {
        case .forever: nil
        case .month: 30 * day
        case .week: 7 * day
        case .day: day
        }
    }
}
