import AVFoundation
import Testing
@testable import DitoKit

struct AudioTests {
    @Test func convertsToSixteenKilohertzMono() throws {
        let format = try #require(AVAudioFormat(standardFormatWithSampleRate: 48_000, channels: 2))
        let converter = try #require(SampleConverter(from: format))
        var total = 0
        for _ in 0..<50 {
            let buffer = try #require(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 960))
            buffer.frameLength = 960
            total += converter.convert(buffer).count
        }
        // One second in, one second out, give or take the resampler's delay.
        #expect(abs(total - 16_000) < 400)
    }

    @Test func loudnessGoesFromSilentToFull() {
        #expect(MicRecorder.loudness(of: [Float](repeating: 0, count: 100)) == 0)
        #expect(MicRecorder.loudness(of: [Float](repeating: 0.9, count: 100)) == 1)
        let talking = MicRecorder.loudness(of: [Float](repeating: 0.05, count: 100))
        #expect(talking > 0.3 && talking < 0.9)
    }
}
