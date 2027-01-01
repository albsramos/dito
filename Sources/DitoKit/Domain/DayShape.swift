import Foundation

/// One day drawn as a line, with a swell for every note. Places along it go from 0 to 1.
struct DayShape: Equatable {
    struct Swell: Equatable {
        let id: UUID
        let hour: Double
        let size: Double
    }

    /// Usually 8 to 20. Wider on days when you talked earlier or later.
    let hours: ClosedRange<Int>
    let swells: [Swell]
    static let steps = 240

    private var span: Double { Double(hours.upperBound - hours.lowerBound) }

    init(items: [HistoryItem], calendar: Calendar = .current) {
        swells = items.map { item in
            let time = calendar.dateComponents([.hour, .minute], from: item.createdAt)
            return Swell(
                id: item.id, hour: Double(time.hour ?? 0) + Double(time.minute ?? 0) / 60,
                size: min(1, 0.3 + Double(item.text.count) / 130))
        }
        var first = min(8, Int(swells.map(\.hour).min() ?? 8))
        var last = max(20, Int((swells.map(\.hour).max() ?? 20).rounded(.up)))
        // Four labels, always on the hour.
        while (last - first) % 3 != 0 { if last < 24 { last += 1 } else { first -= 1 } }
        hours = first...last
    }

    var labels: [Int] { (0...3).map { hours.lowerBound + $0 * (hours.upperBound - hours.lowerBound) / 3 } }

    /// Hours from midnight at a place from 0 to 1.
    func hour(at place: Double) -> Double { Double(hours.lowerBound) + min(1, max(0, place)) * span }

    /// Where an hour sits on the line, from 0 to 1.
    func place(of hour: Double) -> Double { span == 0 ? 0 : min(1, max(0, (hour - Double(hours.lowerBound)) / span)) }

    /// Notes whose swell falls inside the range, inclusive.
    func notes(in range: DayRange) -> Set<UUID> { Set(swells.filter { range.contains($0.hour) }.map(\.id)) }

    /// Hours from midnight, matching the swell the line draws. Minutes, not seconds.
    static func hour(of date: Date, calendar: Calendar = .current) -> Double {
        let time = calendar.dateComponents([.hour, .minute], from: date)
        return Double(time.hour ?? 0) + Double(time.minute ?? 0) / 60
    }

    /// The nearest note to a place and the ones that share its swell. Empty where the line is flat.
    func notes(near place: Double) -> Set<UUID> {
        let hour = Double(hours.lowerBound) + place * span
        let reach = span / 12
        guard let nearest = swells.min(by: { abs($0.hour - hour) < abs($1.hour - hour) }), abs(nearest.hour - hour) < 0.9 * reach
        else { return [] }
        return Set(swells.filter { abs($0.hour - nearest.hour) < 0.35 * reach }.map(\.id))
    }

    /// How high the line swings along the day. Picked notes grow and the others shrink.
    func heights(picked: Set<UUID>) -> [Double] {
        line { hour in
            swells.reduce(0.02) { highest, swell in
                let scale = picked.isEmpty ? 0.85 : picked.contains(swell.id) ? 1.1 : 0.45
                return max(highest, rise(of: swell, at: hour) * swell.size * scale)
            }
        }
    }

    /// How bright it is along the day. Only the notes you picked or point at stay bright.
    func lights(on lit: Set<UUID>) -> [Double] {
        guard !lit.isEmpty else { return line { _ in 0.85 } }
        return line { hour in
            swells.filter { lit.contains($0.id) }.reduce(0.28) { max($0, min(1, 0.28 + 1.4 * rise(of: $1, at: hour))) }
        }
    }

    private func line(_ value: (Double) -> Double) -> [Double] {
        (0...Self.steps).map { value(Double(hours.lowerBound) + Double($0) / Double(Self.steps) * span) }
    }

    private func rise(of swell: Swell, at hour: Double) -> Double {
        let distance = (hour - swell.hour) * 12 / span
        return exp(-distance * distance / 0.12)
    }
}
