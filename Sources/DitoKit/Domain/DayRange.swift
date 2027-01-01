import Foundation

/// A stretch of one day, in hours from midnight. The start is never after the end.
struct DayRange: Equatable, Sendable {
    var start: Double
    var end: Double

    init(_ start: Double, _ end: Double) {
        self.start = min(start, end)
        self.end = max(start, end)
    }

    var span: Double { end - start }

    func contains(_ hour: Double) -> Bool { hour >= start && hour <= end }

    /// Keeps the range on the day's line, and at least `minimum` hours wide.
    func clamped(to hours: ClosedRange<Int>, minimum: Double = 1.0 / 60) -> DayRange {
        let low = Double(hours.lowerBound), high = Double(hours.upperBound)
        var start = min(max(self.start, low), high)
        var end = min(max(self.end, low), high)
        if end - start < minimum {
            if start + minimum <= high { end = start + minimum } else { start = max(low, high - minimum); end = high }
        }
        return DayRange(start, end)
    }

    func moving(leadingTo hour: Double, in hours: ClosedRange<Int>, minimum: Double = 1.0 / 60) -> DayRange {
        DayRange(min(hour, end - minimum), end).clamped(to: hours, minimum: minimum)
    }

    func moving(trailingTo hour: Double, in hours: ClosedRange<Int>, minimum: Double = 1.0 / 60) -> DayRange {
        DayRange(start, max(hour, start + minimum)).clamped(to: hours, minimum: minimum)
    }

    /// Slides the whole range, keeping its width, without leaving the day's line.
    func moved(by delta: Double, in hours: ClosedRange<Int>) -> DayRange {
        let low = Double(hours.lowerBound), high = Double(hours.upperBound)
        var start = self.start + delta, end = self.end + delta
        if start < low { end += low - start; start = low }
        if end > high { start -= end - high; end = high }
        return DayRange(max(low, start), min(high, end))
    }
}
