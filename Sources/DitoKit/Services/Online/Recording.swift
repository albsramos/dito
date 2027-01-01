import Foundation

/// Gets a recording ready to send.
enum Recording {
    static let sampleRate = 16_000
    /// Ten minutes. The smallest limit is Groq's free plan with 25 MB, and this is 19.
    static let longestPart = 600 * sampleRate

    /// The loudest tenth of a second, from 0 to 1. At 0 there's only room noise, which isn't sent: models make up words for it.
    static func loudest(in samples: [Float]) -> Float {
        let length = sampleRate / 10
        return stride(from: 0, to: samples.count, by: length).map {
            VoiceShape.loudness(of: Array(samples[$0..<min($0 + length, samples.count)]))
        }.max() ?? 0
    }

    /// Cuts a long recording where it's quietest, so no word is split.
    static func parts(of samples: [Float], longest: Int = longestPart) -> [[Float]] {
        var parts: [[Float]] = []
        var start = 0
        let step = max(1, min(sampleRate / 10, longest / 20))
        while samples.count - start > longest {
            let end = start + longest
            let places = stride(from: end - longest / 20, through: end - step, by: step)
            func power(at place: Int) -> Float { samples[place..<place + step].reduce(0) { $0 + $1 * $1 } }
            let cut = (places.min { power(at: $0) < power(at: $1) } ?? end - step) + step / 2
            parts.append(Array(samples[start..<cut]))
            start = cut
        }
        parts.append(Array(samples[start...]))
        return parts
    }

    /// 16-bit mono WAV.
    static func wav(_ samples: [Float]) -> Data {
        var data = Data(capacity: 44 + samples.count * 2)
        func add<Number: FixedWidthInteger>(_ number: Number) {
            withUnsafeBytes(of: number.littleEndian) { data.append(contentsOf: $0) }
        }
        let (rate, size) = (UInt32(sampleRate), UInt32(samples.count * 2))
        data.append(Data("RIFF".utf8)); add(36 + size); data.append(Data("WAVEfmt ".utf8))
        add(UInt32(16)); add(UInt16(1)); add(UInt16(1)); add(rate); add(rate * 2); add(UInt16(2)); add(UInt16(16))
        data.append(Data("data".utf8)); add(size)
        for sample in samples { add(Int16(max(-1, min(1, sample)) * 32767)) }
        return data
    }
}
