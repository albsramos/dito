/// Where a speech model is between pressing Download and being usable.
public enum ModelDownload: Equatable, Sendable {
    /// From 0 to 1.
    case downloading(Double)
    /// Everything has arrived, and macOS is getting it ready for this Mac's chip. There's no telling how far along it is.
    case preparing

    public var title: String {
        switch self {
        case .downloading(let fraction): "Downloading \(Int(fraction * 100))%"
        case .preparing: "Getting it ready"
        }
    }

    public var fraction: Double {
        switch self {
        case .downloading(let fraction): fraction
        case .preparing: 1
        }
    }

    /// The later of two updates, because they can arrive out of order.
    func advanced(to next: ModelDownload) -> ModelDownload {
        switch (self, next) {
        case (.downloading(let old), .downloading(let new)): .downloading(max(old, new))
        case (.preparing, _), (_, .preparing): .preparing
        }
    }
}
