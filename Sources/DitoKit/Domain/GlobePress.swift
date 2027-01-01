/// Tells a press of fn by itself from fn held for another key, such as fn and an arrow.
struct GlobePress {
    /// A longer hold was meant for something else, or for nothing.
    static let longest = 0.8

    private var start: (time: Double, keys: UInt32)?

    /// `keys` is how many keys have been pressed since the Mac started. Returns true when a press by itself ends.
    mutating func change(isDown: Bool, isAlone: Bool, keys: UInt32, at time: Double) -> Bool {
        guard isAlone else {
            start = nil
            return false
        }
        if isDown {
            start = (time, keys)
            return false
        }
        defer { start = nil }
        guard let start else { return false }
        return keys == start.keys && time - start.time < Self.longest
    }
}
