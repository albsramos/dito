import Foundation

/// How a dictation sounded, in at most 24 numbers from 0 to 100. Far too little to hear anything in it.
public enum VoiceShape {
    public static let slots = 24

    /// One number per half second, or 24 spread over a longer recording.
    static func measure(_ samples: [Float], rate: Int) -> [Int] {
        guard samples.count >= slots else { return [] }
        let count = min(slots, max(3, samples.count * 2 / rate))
        let length = samples.count / count
        // A few thousand samples say enough about a stretch of any length.
        let gap = max(1, length / 2000)
        return (0..<count).map { slot in
            let part = stride(from: slot * length, to: (slot + 1) * length, by: gap).map { samples[$0] }
            return Int(loudness(of: part) * 100)
        }
    }

    /// A stand-in for notes from before Dito kept these numbers. The same words always look the same.
    static func sketch(from text: String) -> [Int] {
        let words = text.split(whereSeparator: \.isWhitespace)
        guard !words.isEmpty else { return [] }
        let count = min(slots, max(3, words.count))
        return (0..<count).map { slot in
            let word = words[slot * words.count / count]
            return 30 + word.unicodeScalars.reduce(slot * 7) { ($0 * 31 + Int($1.value)) % 997 } % 60
        }
    }

    /// Maps quiet room noise to 0 and close, clear speech to about 1.
    static func loudness(of samples: [Float]) -> Float {
        guard !samples.isEmpty else { return 0 }
        let power = samples.reduce(0) { $0 + $1 * $1 } / Float(samples.count)
        let decibels = 10 * log10(max(power, 1e-10))
        return min(1, max(0, (decibels + 50) / 35))
    }

    /// The height at a place from 0 to 1, flowing from one number to the next. Short notes sit in
    /// the middle and leave the rest flat.
    static func height(at place: Double, in levels: [Int]) -> Double {
        guard !levels.isEmpty else { return 0 }
        func level(_ index: Int) -> Double { levels.indices.contains(index) ? max(0.12, Double(levels[index]) / 100) : 0 }
        // A word or two still gets a third of the width.
        let room = Double(max(levels.count, slots / 3))
        let position = (place * Double(slots) - (Double(slots) - room) / 2) * Double(levels.count) / room - 0.5
        let index = Int(position.rounded(.down))
        let part = position - Double(index)
        let smooth = part * part * (3 - 2 * part)
        // Eases in and out at the very ends, so no wave looks cut off.
        let edge = min(1, place * 8, (1 - place) * 8)
        return (level(index) + (level(index + 1) - level(index)) * smooth) * max(0, edge)
    }
}
