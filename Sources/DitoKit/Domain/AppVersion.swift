/// A version such as 0.2.0. Releases on GitHub are tagged with it: v0.2.0.
public struct AppVersion: Comparable, Sendable {
    private let parts: [Int]
    public var title: String { parts.map(String.init).joined(separator: ".") }

    public init?(_ text: String) {
        let numbers = (text.hasPrefix("v") ? text.dropFirst() : text[...]).split(separator: ".", omittingEmptySubsequences: false)
        parts = numbers.compactMap { Int($0) }
        if parts.count != 3 || numbers.count != 3 { return nil }
    }

    /// Part by part, so 0.10.0 is newer than 0.9.0.
    public static func < (left: AppVersion, right: AppVersion) -> Bool { left.parts.lexicographicallyPrecedes(right.parts) }
}
