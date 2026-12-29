@preconcurrency import AVFoundation

/// Converts audio of any format to the 16 kHz mono samples the models expect.
/// Keep one per recording: it carries state from one buffer to the next.
public final class SampleConverter {
    public static let sampleRate = 16_000

    private let converter: AVAudioConverter
    private let output: AVAudioFormat

    public init?(from input: AVAudioFormat) {
        guard input.sampleRate > 0,
              let output = AVAudioFormat(
                commonFormat: .pcmFormatFloat32, sampleRate: Double(Self.sampleRate), channels: 1, interleaved: false),
              let converter = AVAudioConverter(from: input, to: output)
        else { return nil }
        // Interfaces with many inputs have no standard mixdown, so take the first one.
        if input.channelCount > 2 { converter.channelMap = [0] }
        self.converter = converter
        self.output = output
    }

    public func convert(_ buffer: AVAudioPCMBuffer) -> [Float] {
        let ratio = output.sampleRate / buffer.format.sampleRate
        let capacity = AVAudioFrameCount(Double(buffer.frameLength) * ratio) + 64
        guard let converted = AVAudioPCMBuffer(pcmFormat: output, frameCapacity: capacity) else { return [] }
        var isConsumed = false
        var error: NSError?
        converter.convert(to: converted, error: &error) { _, status in
            if isConsumed {
                status.pointee = .noDataNow
                return nil
            }
            isConsumed = true
            status.pointee = .haveData
            return buffer
        }
        guard error == nil, let channel = converted.floatChannelData?[0] else { return [] }
        return Array(UnsafeBufferPointer(start: channel, count: Int(converted.frameLength)))
    }

    public static func samples(fromFile url: URL) throws -> [Float] {
        let file = try AVAudioFile(forReading: url)
        guard let converter = SampleConverter(from: file.processingFormat),
              let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: 4096)
        else { throw CocoaError(.fileReadUnsupportedScheme) }
        var samples: [Float] = []
        while file.framePosition < file.length {
            try file.read(into: buffer)
            samples += converter.convert(buffer)
        }
        return samples
    }
}
